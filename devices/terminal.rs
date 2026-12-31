// Linux I/O adapter for the linked Gen-10 desktop.
use serde_json::{json, Value};
use std::{
    fs::File,
    io::{self, BufRead, Read, Write},
    os::fd::{AsRawFd, FromRawFd},
    sync::atomic::{AtomicBool, Ordering},
};

type Result<T> = std::result::Result<T, Box<dyn std::error::Error>>;
static STOP: AtomicBool = AtomicBool::new(false);
extern "C" fn stop(_: i32) {
    STOP.store(true, Ordering::Relaxed);
}

// Provider decisions are obtained directly, never decoded from client packets.
extern "C" {
    fn mncs_terminal_authorize(
        bound: u64,
        requested: u64,
        device: u64,
        current: u64,
        rights: u64,
        operation: u64,
        generation: u64,
        live: u64,
        remaining: u64,
        bytes: u64,
    ) -> u64;
}
fn device(fd: i32) -> Result<u64> {
    let mut st: libc::stat = unsafe { std::mem::zeroed() };
    if unsafe { libc::fstat(fd, &mut st) } != 0 {
        return Err(io::Error::last_os_error().into());
    }
    Ok(st.st_rdev)
}
struct Lease {
    bound: i32,
    device: u64,
    artifact: Value,
    generation: u64,
    managed: bool,
    deadline: std::time::Instant,
    checkout: Option<(Value, Value)>,
}
impl Lease {
    fn require(&mut self, fd: i32, op: u64, n: usize) -> Result<()> {
        self.check()?;
        let current = device(fd)?;
        let remaining = if self.managed {
            self.deadline
                .saturating_duration_since(std::time::Instant::now())
                .as_nanos() as u64
        } else {
            u64::MAX
        };
        let permit = unsafe {
            mncs_terminal_authorize(
                self.bound as u64,
                fd as u64,
                self.device,
                current,
                15,
                op,
                self.generation,
                self.generation,
                remaining,
                n as u64,
            )
        };
        if permit == 0 || permit != fd as u64 {
            return Err("VM descriptor authority denied".into());
        }
        Ok(())
    }
    fn check(&mut self) -> Result<()> {
        use std::{
            env,
            process::{Command, Stdio},
            time::{Duration, Instant, SystemTime, UNIX_EPOCH},
        };
        if !self.managed || Instant::now() < self.deadline {
            return Ok(());
        }
        let session = env::var("MNCS_DESKTOP_SESSION")?;
        let actor = env::var("MNCS_DESKTOP_CONSUMER")?;
        let claim = env::var("MNCS_TERMINAL_CLAIM")?;
        let config = env::var("MNCS_RELATIONS_CONFIG")?;
        if !session.starts_with("ses_")
            || actor.is_empty()
            || claim.is_empty()
            || !std::path::Path::new(&config).is_absolute()
        {
            return Err("missing terminal authority".into());
        }
        let policy: Value = serde_json::from_reader(File::open(config)?)?;
        if policy.get("basis").is_some_and(|v| v != "peer-quorum") {
            return Err("unsupported terminal clock".into());
        }
        let target =
            std::env::current_dir()?.join(format!("devices/grants/tty{}.json", self.bound));
        if target.canonicalize()? != target {
            return Err("aliased terminal grant".into());
        }
        let grant: Value = serde_json::from_reader(File::open(&target)?)?;
        if grant
            != json!({"schema":"mncs.terminal/1","descriptor":self.bound,"artifact":self.artifact,
                     "operations":["attach","extent","read","write"]})
        {
            return Err("wrong terminal grant".into());
        }
        let started = Instant::now();
        let output = Command::new("timeout")
            .args([
                "-k",
                "1",
                "15",
                "mncs-env",
                "authority",
                &session,
                "--consumer",
                &actor,
                "--action",
                "execute",
                "--target",
            ])
            .arg(target)
            .args(["--claim-id", &claim])
            .stdin(Stdio::null())
            .output()?;
        if !output.status.success() {
            return Err("terminal provider unavailable".into());
        }
        let doc: Value = serde_json::from_slice(&output.stdout)?;
        let ev = &doc["evaluation"];
        let r = &ev["relations"];
        let sampled = Instant::now();
        let now = SystemTime::now().duration_since(UNIX_EPOCH)?;
        let at = r["observed_at"]
            .as_u64()
            .ok_or("missing terminal observation")?;
        if doc["context"]["subject"] != actor
            || ev["verdict"] != "allow"
            || r["outcome"] != "Proceed"
            || r["unresolved"] != json!([])
            || !r["resource"]
                .as_str()
                .unwrap_or("")
                .starts_with("checkout:")
            || ["revision", "snapshot"]
                .iter()
                .any(|k| r[*k].as_str().unwrap_or("").is_empty())
            || at > now.as_secs()
            || now.as_secs() - at >= 30
            || started.elapsed() >= Duration::from_secs(15)
        {
            return Err("terminal authority denied".into());
        }
        let current = (r["resource"].clone(), r["revision"].clone());
        if self.checkout.as_ref().is_some_and(|old| old != &current) {
            return Err("terminal checkout changed".into());
        }
        self.checkout = Some(current);
        self.generation = self.generation.checked_add(1).ok_or("lease generation")?;
        let remaining = Duration::from_secs(at + 30) - now;
        self.deadline = sampled + remaining.min(Duration::from_secs(5));
        if Instant::now() >= self.deadline {
            return Err("expired terminal authority".into());
        }
        Ok(())
    }
}
struct Tty {
    lease: Lease,
    file: File,
    saved: libc::termios,
    leave: Vec<u8>,
}
impl Drop for Tty {
    fn drop(&mut self) {
        unsafe {
            libc::tcsetattr(self.file.as_raw_fd(), libc::TCSANOW, &self.saved);
        }
        let _ = self.file.write_all(&self.leave);
    }
}
impl Tty {
    fn send(&mut self, mut bytes: &[u8]) -> Result<()> {
        while !bytes.is_empty() {
            self.lease.require(self.file.as_raw_fd(), 4, bytes.len())?;
            let n = self.file.write(bytes)?;
            if n == 0 {
                return Err("short terminal write".into());
            }
            bytes = &bytes[n..];
        }
        Ok(())
    }
    fn extent(&mut self) -> Result<(u16, u16)> {
        self.lease.require(self.file.as_raw_fd(), 2, 0)?;
        let mut size: libc::winsize = unsafe { std::mem::zeroed() };
        if unsafe { libc::ioctl(self.file.as_raw_fd(), libc::TIOCGWINSZ, &mut size) } < 0 {
            return Err(io::Error::last_os_error().into());
        }
        Ok(if size.ws_row == 0 || size.ws_col == 0 {
            (24, 80)
        } else {
            (size.ws_row, size.ws_col)
        })
    }
    fn packet(&mut self, session: &mut Session, old: (u16, u16)) -> Result<Vec<Value>> {
        let mut data = Vec::new();
        let mut p = [
            libc::pollfd {
                fd: self.file.as_raw_fd(),
                events: libc::POLLIN,
                revents: 0,
            },
            libc::pollfd {
                fd: 0,
                events: 0,
                revents: 0,
            },
        ];
        loop {
            if STOP.load(Ordering::Relaxed) {
                return Err("interrupted".into());
            }
            if data.is_empty() && self.extent()? != old {
                break;
            }
            let wait = native(
                session,
                "packet_wait_ms",
                json!([{"sequence":{"values":data}}]),
            )?;
            let timeout = i32::try_from(wait["integer"]["value"].as_u64().ok_or("packet wait")?)?;
            if timeout == 0 {
                break;
            }
            self.lease.require(self.file.as_raw_fd(), 3, 0)?;
            let rc = unsafe { libc::poll(p.as_mut_ptr(), 2, timeout) };
            if rc < 0 {
                let e = io::Error::last_os_error();
                if e.kind() == io::ErrorKind::Interrupted {
                    continue;
                }
                return Err(e.into());
            }
            if p[1].revents != 0 {
                return Err("session closed".into());
            }
            if rc == 0 {
                if data.is_empty() {
                    continue;
                }
                break;
            }
            let mut b = [0u8];
            self.lease.require(self.file.as_raw_fd(), 3, 1)?;
            if self.file.read(&mut b)? != 1 {
                return Err("terminal closed".into());
            }
            data.push(num(b[0] as u64));
        }
        Ok(data)
    }
}
fn num(n: u64) -> Value {
    json!({"integer":{"type":{"bits":64,"signed":false},"value":n}})
}
include!("native.rs");
fn native(s: &mut Session, name: &str, args: Value) -> Result<Value> {
    let (_, v) = call(
        s,
        json!({"schema_version":"0.1","target":{"module":"tui.desktop_core","function":name},
                            "arguments":args,"step_budget":100000}),
    )?;
    Ok(v[0].clone())
}
fn control(s: &mut Session, op: u64, pointer: bool) -> Result<Vec<u8>> {
    let v = native(
        s,
        "terminal_bytes",
        json!([num(op),{"boolean":{"value":pointer}}]),
    )?;
    v["sequence"]["values"]
        .as_array()
        .ok_or("bad bytes")?
        .iter()
        .map(|x| Ok(u8::try_from(x["byte"]["value"].as_u64().ok_or("byte")?)?))
        .collect()
}
fn main() -> Result<()> {
    let mut args = std::env::args().skip(1);
    let mut s = Session::open()?;
    match args.next().as_deref() {
        Some("--identity") => {
            println!("{}", ID);
            return Ok(());
        }
        Some("--serve") => {
            println!(
                "{}",
                json!({"schema_version":"mncs.vm.session/1","artifact_id":ID})
            );
            return serve(&mut s, None);
        }
        Some("--tty") => {}
        _ => return Err("mode".into()),
    }
    let fd: i32 = args.next().ok_or("descriptor")?.parse()?;
    let pointer = args.next().as_deref() == Some("1");
    if !(3..=6).contains(&fd)
        || unsafe { libc::isatty(fd) } != 1
        || unsafe { libc::fcntl(fd, libc::F_GETFL) } & libc::O_ACCMODE != libc::O_RDWR
    {
        return Err("expected duplex TTY".into());
    }
    let managed =
        args.next().as_deref() == Some("1") || std::env::var_os("MNCS_RELATIONS_CONFIG").is_some();
    if unsafe { libc::fcntl(fd, libc::F_SETFD, libc::FD_CLOEXEC) } < 0 {
        return Err(io::Error::last_os_error().into());
    }

    let (r, v) = call(
        &mut s,
        json!({"schema_version":"0.1","target":{"module":"tui.desktop_core","function":"terminal_descriptor"},
        "arguments":[num(fd as u64),{"boolean":{"value":true}}],"step_budget":10000}),
    )?;
    if v[0]["integer"]["value"] != fd {
        return Err("unbound TTY".into());
    }
    let mut lease = Lease {
        bound: fd,
        device: device(fd)?,
        artifact: r["artifact_id"].clone(),
        generation: 1,
        managed,
        deadline: std::time::Instant::now(),
        checkout: None,
    };
    lease.require(fd, 1, 0)?;
    let mut saved = unsafe { std::mem::zeroed() };
    if unsafe { libc::tcgetattr(fd, &mut saved) } != 0 {
        return Err(io::Error::last_os_error().into());
    }
    let mut tty = Tty {
        lease,
        file: unsafe { File::from_raw_fd(fd) },
        saved,
        leave: control(&mut s, 3, pointer)?,
    };
    let mut mode = saved;
    mode.c_lflag &= !(libc::ECHO | libc::ICANON);
    mode.c_cc[libc::VMIN] = 1;
    mode.c_cc[libc::VTIME] = 0;
    unsafe {
        for sig in [libc::SIGTERM, libc::SIGINT, libc::SIGHUP] {
            libc::signal(sig, stop as *const () as usize);
        }
        tty.lease.require(fd, 1, 0)?;
        if libc::tcsetattr(fd, libc::TCSANOW, &mode) != 0 {
            return Err(io::Error::last_os_error().into());
        }
    }

    tty.send(&control(&mut s, 1, pointer)?)?;
    let clear = control(&mut s, 2, pointer)?;
    let extent = tty.extent()?;
    println!(
        "{}",
        json!({"schema_version":"mncs.vm.session/1","artifact_id":r["artifact_id"],"rows":extent.0,"cols":extent.1})
    );
    serve(&mut s, Some((tty, extent, clear)))
}
fn serve(s: &mut Session, mut device: Option<(Tty, (u16, u16), Vec<u8>)>) -> Result<()> {
    let mut input = io::stdin().lock();
    loop {
        let mut line = String::new();
        if input.by_ref().take(262145).read_line(&mut line)? == 0 || STOP.load(Ordering::Relaxed) {
            break;
        }
        if line.len() > 262144 {
            return Err("oversize".into());
        }
        let msg: Value = serde_json::from_str(&line)?;
        if msg["id"] == "tty-read" {
            let (tty, extent, _) = device.as_mut().ok_or("no tty")?;
            let bytes = tty.packet(s, *extent)?;
            *extent = tty.extent()?;
            let key = native(s, "key_event", json!([{"sequence":{"values":bytes}}]))?;
            println!(
                "{}",
                json!({"id":"tty-read","key":key["integer"]["value"],"rows":extent.0,"cols":extent.1})
            );
            continue;
        }
        let (mut record, values) = call(s, msg["request"].clone())?;
        if let (Some((tty, _, clear)), true) = (
            device.as_mut(),
            msg["id"] == "paint" || msg["id"] == "footer",
        ) {
            if record["callable_name"] != "tui.desktop_core::paint" {
                return Err("invalid paint binding".into());
            }
            let mut text = String::new();
            for cp in values[0]["sequence"]["values"].as_array().ok_or("paint")? {
                let ch = char::from_u32(u32::try_from(
                    cp["integer"]["value"].as_u64().ok_or("glyph")?,
                )?)
                .ok_or("character")?;
                if ch.is_control() && ch != '\n' {
                    return Err("control".into());
                }
                text.push(ch);
            }

            if msg["id"] == "paint" {
                tty.send(clear)?
            } else {
                tty.send(b"\r\n")?
            }

            tty.send(text.as_bytes())?;
        }
        record["arguments"] = Value::Null;
        record["returned"] = Value::Null;
        println!(
            "{}",
            json!({"id":msg["id"],"ok":true,"result":{"record":record,"execution":{"status":"returned","returned":values}}})
        );
    }
    Ok(())
}
