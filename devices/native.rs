// Fixed typed transport for generated Gen-10 functions. No guest code loader.
include!(concat!(env!("MNCS_DEVICE_OUT"), "/dispatch.rs"));
const ID: &str = env!("MNCS_DEVICE_ID");
struct Session(Value);
impl Session {
    fn open() -> Result<Self> {
        Ok(Self(serde_json::from_str(include_str!(concat!(
            env!("MNCS_DEVICE_OUT"),
            "/schema.json"
        )))?))
    }
}
fn encode(t: &Value, v: &Value, b: &mut Vec<u8>) -> Result<()> {
    if t == "integer" {
        b.extend_from_slice(
            &v["integer"]["value"]
                .as_u64()
                .ok_or("expected unsigned integer")?
                .to_ne_bytes(),
        );
    } else if t == "boolean" {
        b.push(v["boolean"]["value"].as_bool().ok_or("expected boolean")? as u8);
    } else if let Some(fields) = t["fields"].as_array() {
        if v["record"]["name"] != t["record"] {
            return Err("wrong record".into());
        }
        let items = v["record"]["fields"].as_array().ok_or("expected fields")?;
        if items.len() != fields.len() {
            return Err("wrong field count".into());
        }
        for f in fields {
            let item = items.iter().find(|x| x[0] == f[0]).ok_or("missing field")?;
            encode(&f[1], &item[1], b)?;
        }
    } else if let Some(element) = t.get("sequence") {
        let seq = v["sequence"]["values"]
            .as_array()
            .ok_or("expected sequence")?;
        let max = t["limit"].as_u64().ok_or("missing bound")?;
        let n = seq.len() as u64;
        if n > max || (t["exact"] == true && n != max) {
            return Err("sequence bound".into());
        }
        b.extend_from_slice(&n.to_ne_bytes());
        for x in seq {
            encode(element, x, b)?;
        }
    } else {
        return Err("unsupported input".into());
    }
    Ok(())
}
fn wire(t: &Value, v: &Value) -> Result<Value> {
    if t == "integer" {
        return Ok(num(v.as_u64().ok_or("bad integer")?));
    }
    if t == "byte" {
        return Ok(json!({"byte":{"value":v}}));
    }
    if t == "boolean" {
        return Ok(json!({"boolean":{"value":v}}));
    }
    if let Some(fields) = t["fields"].as_array() {
        let mut result = Vec::new();
        for f in fields {
            let key = f[0].as_str().ok_or("field")?;
            result.push(json!([key, wire(&f[1], &v[key])?]));
        }
        return Ok(json!({"record":{"name":t["record"],"fields":result}}));
    }
    let items = v
        .as_array()
        .ok_or("bad result sequence")?
        .iter()
        .map(|x| wire(&t["sequence"], x))
        .collect::<Result<Vec<_>>>()?;
    Ok(json!({"sequence":{"values":items}}))
}
fn call(s: &mut Session, req: Value) -> Result<(Value, Value)> {
    if req["target"]["module"] != "tui.desktop_core" || req["schema_version"] != "0.1" {
        return Err("wrong target".into());
    }
    let name = req["target"]["function"]
        .as_str()
        .ok_or("missing function")?;
    let spec = s.0.get(name).ok_or("unbound function")?;
    let types = spec[0].as_array().ok_or("schema")?;
    let args = req["arguments"].as_array().ok_or("arguments")?;
    if types.len() != args.len() {
        return Err("arity".into());
    }
    let mut b = Vec::new();
    for (t, v) in types.iter().zip(args) {
        encode(t, v, &mut b)?;
    }
    let mut out = vec![0u8; 65536];
    let count = usize::try_from(invoke(name, &mut b, &mut out))?;
    let doc: Value = serde_json::from_slice(out.get(..count).ok_or("output limit")?)?;
    if doc["status"] != "ok" {
        return Err("native call failed".into());
    }
    Ok((
        json!({"artifact_id":ID,"callable_name":format!("tui.desktop_core::{name}"),"backend":"gen10-c11"}),
        json!([wire(&spec[1], &doc["value"])?]),
    ))
}
