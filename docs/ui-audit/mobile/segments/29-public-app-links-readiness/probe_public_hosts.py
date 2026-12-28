from concurrent.futures import ThreadPoolExecutor
from datetime import datetime,timezone
from pathlib import Path
import hashlib,json,re,urllib.request,urllib.error
class NoRedirect(urllib.request.HTTPRedirectHandler):
 def redirect_request(self,*args,**kwargs):return None
opener=urllib.request.build_opener(NoRedirect)
urls=[f'https://{host}{path}' for host in ['www.usebonde.com','usebonde.com','staging.usebonde.com'] for path in ['/','/.well-known/assetlinks.json','/.well-known/apple-app-site-association','/app/home']]
def probe(url):
 row={'url':url,'method':'GET','redirect_policy':'do not follow; record first response'}
 try:
  try:r=opener.open(urllib.request.Request(url,headers={'User-Agent':'Bonde-readiness-audit/1.0'}),timeout=15)
  except urllib.error.HTTPError as e:r=e
  with r:
   body=r.read(2000000);row.update(status=r.code,content_type=r.headers.get('Content-Type'),location=r.headers.get('Location'),body_bytes_read=len(body),body_sha256=hashlib.sha256(body).hexdigest())
   title=re.search(r'<title[^>]*>(.*?)</title>',body.decode('utf-8',errors='replace'),re.S|re.I)
   if title:row['html_title']=title[1]
   try:
    j=json.loads(body);row['json_valid']=True;row['json_top_level_type']=type(j).__name__
   except (ValueError,UnicodeDecodeError):row['json_valid']=False
 except Exception as e:row.update(transport_error=type(e).__name__+': '+str(e))
 return row
if __name__=='__main__':
 with ThreadPoolExecutor(max_workers=4) as pool:records=list(pool.map(probe,urls))
 data={'checked_utc':datetime.now(timezone.utc).isoformat(),'scope':'Read-only unauthenticated public HTTP probes; no cookies,credentials,form submission or deployment. First responses only; no origin/hosting diagnosis inferred from error pages.','records':records}
 Path(__file__).with_name('public-http-evidence.json').write_text(json.dumps(data,indent=2)+'\n')
 for x in records:print(x['url'],x.get('status',x.get('transport_error')),x.get('content_type'),x.get('location',''))
