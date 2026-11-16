#!/usr/bin/env python3
"""Session lid policy: verified-lock suspend, or laptop-panel-only blanking."""
import glob,json,os,pathlib,select,signal,socket,subprocess,sys,time

def read_lid():
    paths=glob.glob('/proc/acpi/button/lid/*/state')
    values=[]
    for name in paths:
        try: values.append(pathlib.Path(name).read_text().split()[-1])
        except (OSError,IndexError): pass
    if 'closed' in values: return True
    if values and all(v=='open' for v in values): return False
    return None

class LidPolicy:
    def __init__(self, run, marker):
        self.run=run; self.marker=marker; self.previous=None
        try: self.owned=set(json.loads(marker.read_text()))
        except (OSError,ValueError): self.owned=set()
    def save(self): self.marker.write_text(json.dumps(sorted(self.owned)))
    def outputs(self):
        return json.loads(self.run(['niri','msg','-j','outputs'],capture=True))
    def restore(self):
        for name in list(self.owned):
            self.run(['niri','msg','output',name,'on']); self.owned.remove(name); self.save()
    def update(self, closed, caffeine, outputs_changed=False):
        if closed is None: return
        state=(closed,caffeine)
        changed=state!=self.previous
        self.previous=state
        if not closed:
            if self.owned: self.restore()
        elif caffeine:
            if changed or outputs_changed:
                for name,info in self.outputs().items():
                    if name.startswith(('eDP-','LVDS-','DSI-')) and info.get('logical') is not None:
                        # Record ownership before issuing the operation to recover after crashes.
                        self.owned.add(name); self.save()
                        self.run(['niri','msg','output',name,'off'])
        elif changed:
            # Do not expose an unlocked panel if Caffeine was turned off while closed.
            self.run([str(CONFIG/'swaylock/lock.sh')])
            self.restore()
            self.run([str(CONFIG/'eww/scripts/suspend.sh')])

CONFIG=pathlib.Path(os.environ.get('XDG_CONFIG_HOME',str(pathlib.Path.home()/'.config')))
def run(args,capture=False):
    return subprocess.run(args,check=True,stdout=subprocess.PIPE,stderr=subprocess.PIPE,
                          text=True,timeout=8 if args[0]=='niri' else None).stdout

def main():
    runtime=pathlib.Path(os.environ['XDG_RUNTIME_DIR'])
    flag=runtime/'caffeine.active'
    policy=LidPolicy(run,runtime/'caffeine-disabled-outputs.json')
    events=subprocess.Popen(['niri','msg','-j','event-stream'],stdout=subprocess.PIPE,stderr=subprocess.DEVNULL)
    signal.signal(signal.SIGTERM,lambda *_:sys.exit(0))
    with socket.socket(socket.AF_UNIX,socket.SOCK_DGRAM) as s:
        addr=os.environ['NOTIFY_SOCKET']; s.connect('\0'+addr[1:] if addr.startswith('@') else addr);s.sendall(b'READY=1')
    # Restore Anti Jual after a compositor restart within the same login.
    if (runtime/'anti-jual.enabled').exists():
        subprocess.run(['systemctl','--user','--no-block','start','anti-jual.service'])
    changed=True; buffer=b''
    try:
        while True:
            try: policy.update(read_lid(),flag.exists(),changed)
            except (subprocess.SubprocessError,OSError,ValueError) as e:
                print(f'Lid action failed: {e}',file=sys.stderr,flush=True)
                subprocess.run(['notify-send','Lid action failed','The laptop was left awake. Check the lock and power services.'])
            changed=False
            if events.poll() is not None: raise RuntimeError('Niri event stream disconnected')
            ready,_,_=select.select([events.stdout],[],[],1)
            if ready:
                data=os.read(events.stdout.fileno(),65536)
                if not data: raise RuntimeError('Niri event stream ended')
                buffer+=data
                while b'\n' in buffer:
                    line,buffer=buffer.split(b'\n',1)
                    if b'OutputsChanged' in line: changed=True
    finally:
        events.terminate()
        try: events.wait(timeout=2)
        except subprocess.TimeoutExpired: events.kill()
        # Best effort: only outputs this service disabled are restored.
        try: policy.restore()
        except Exception: pass

if __name__=='__main__': main()
