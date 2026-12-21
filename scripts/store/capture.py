"""Record the actual release in Chromium, using the ordinary test pilot, at 30 fps.
Run after npm run build from the repository root. Nothing under scripts is shipped in the game."""
from http.server import SimpleHTTPRequestHandler,ThreadingHTTPServer
import base64
import threading
import shutil
import subprocess
import sys
from pathlib import Path
from playwright.sync_api import sync_playwright

OUT=Path(sys.argv[1])
OUT.mkdir(parents=True,exist_ok=True)
preset=sys.argv[2]
work=Path('dist/capture')
work.mkdir(parents=True,exist_ok=True)
sizes={'wide':(1280,720),'tall':(720,1280),'preview':(800,470)}
name=preset.split('-')[0]
w,h=sizes[name]
stills=preset.endswith('-screens')
check=preset.endswith('-test') or stills
if stills:
    w,h=w*3//2,h*3//2
    work=work/'hd'
    work.mkdir(exist_ok=True)
# The cut points follow the downbeats of Чайка FM (116 bpm).
shots=[(0,0,1,.36,148,3.06),(8,19,5,4.82,519),(15,101,4,.02,1236),
       (20,102,6,4.05,987),(9,17,3,-3.12,3)]
# Show both the opening bounce and an airborne bonus in the short cut.
if name=='preview':shots=[shots[0],shots[3]]
frames=124
class Quiet(SimpleHTTPRequestHandler):
    def log_message(self,*a):
        pass
with ThreadingHTTPServer(('127.0.0.1',0),Quiet) as s,sync_playwright() as pw:
    threading.Thread(target=s.serve_forever,daemon=True).start()
    b=pw.chromium.launch(executable_path=shutil.which('chromium'))
    p=b.new_page(viewport=dict(width=w,height=h),device_scale_factor=1,has_touch=True)
    p.on('pageerror',lambda e: print('Page error',e,flush=True))
    p.on('console',lambda msg:print('Warning',msg.text[:100]) if msg.type in ('warning','error') else None)
    p.add_init_script(path='scripts/store/audio.js')
    driver=Path('tests/pilot.js').read_text()+'\n'+Path('scripts/store/replay.js').read_text()
    def drive(route):
        response=route.fetch()
        route.fulfill(response=response,body=response.text()+'\n'+driver)
    p.route('**/sdk.js',lambda route:route.fulfill(content_type='application/javascript',body=''))
    p.route('**/gull/main.js',drive)
    p.goto('http://127.0.0.1:'+str(s.server_port)+'/dist/yandex/')
    p.wait_for_selector('#loading',state='hidden')
    master=work/(name+'.mp4')
    if not check:
        ff=subprocess.Popen(['ffmpeg','-hide_banner','-loglevel','error','-y','-f','image2pipe','-framerate','30',
            '-vcodec','mjpeg','-i','-','-an','-vcodec','libx264','-preset','veryfast','-threads','2','-crf','15',
            '-pix_fmt','yuv420p','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709',
            '-vf','scale=out_color_matrix=bt709','-movflags','+faststart',str(master)],stdin=subprocess.PIPE)
    for n,shot in enumerate(shots):
        p.evaluate('startShot',shot)
        for i in range(frames):
            result=p.evaluate('replayFrame',n*frames+i)
            if i in (38,81) or (n==4 and i==117) or (stills and i in (10,26,56,70,95,108)) or (check and n in (0,3) and i in (29,42,49,59,64,76,83,87,92)):
                p.screenshot(path=str(work/(name+f'-{n}-{i}.png')))
            if not check:
                ff.stdin.write(p.screenshot(type='jpeg',quality=97))
        print(n,result,flush=True)
        if n==4:
            assert result[-1]==3, 'Trailer must end with a three-star run'
    if not check:
        ff.stdin.close()
        assert ff.wait()==0
        if name!='preview':
            raw=base64.b64decode(p.evaluate('soundtrack()'))
            subprocess.run(['ffmpeg','-loglevel','error','-y','-i',str(master),'-f','s16le','-ar','44100','-ac','1','-i','pipe:0',
              '-c:v','copy','-c:a','aac','-b:a','128k','-af','volume=4dB,afade=t=out:st=20.1:d=0.55',
              '-t',str(len(shots)*frames/30),'-movflags','+faststart',str(OUT/('trailer-'+name+'.mp4'))],input=raw,check=True)
            p.evaluate('openMapForStore()')
            p.wait_for_timeout(680)
            p.screenshot(path=str(work/(name+'-map.png')))
        else:
            shutil.copyfile(master,OUT/'preview-800x470.mp4')
    if stills:
        p.evaluate('openMapForStore()')
        p.wait_for_timeout(680)
        p.screenshot(path=str(work/(name+'-map.png')))
    b.close()
    s.shutdown()
