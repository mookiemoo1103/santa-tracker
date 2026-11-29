const ALLOWED_ORIGIN = "https://mookiemoo1103.github.io";
const MAX_FILE_SIZE = 100 * 1024 * 1024;
const ALLOWED_PREFIXES = ["image/", "video/"];

function cors(origin) {
  const allowed = origin === ALLOWED_ORIGIN;
  return {
    "Access-Control-Allow-Origin": allowed ? origin : ALLOWED_ORIGIN,
    "Access-Control-Allow-Methods": "GET,POST,DELETE,OPTIONS",
    "Access-Control-Allow-Headers": "Authorization,Content-Type,X-File-Name",
    "Access-Control-Max-Age": "86400",
    "Vary": "Origin"
  };
}
function json(data, status=200, headers={}) {
  return new Response(JSON.stringify(data), {status,headers:{"Content-Type":"application/json; charset=utf-8",...headers}});
}
async function requireAdmin(request, env) {
  const auth = request.headers.get("Authorization") || "";
  const token = auth.startsWith("Bearer ") ? auth.slice(7) : "";
  if (!token) return false;
  try {
    const verify = await fetch("https://identitytoolkit.googleapis.com/v1/accounts:lookup?key=" + encodeURIComponent(env.FIREBASE_API_KEY), {
      method:"POST", headers:{"Content-Type":"application/json"}, body:JSON.stringify({idToken:token})
    });
    if (!verify.ok) return false;
    const data = await verify.json();
    return data.users?.[0]?.localId === env.ADMIN_UID;
  } catch { return false; }
}
function safeName(name) {
  return (name || "upload").replace(/[^a-zA-Z0-9._-]/g,"_").slice(-120) || "upload";
}
export default {
  async fetch(request, env) {
    const origin = request.headers.get("Origin") || "";
    const headers = cors(origin);
    if (request.method === "OPTIONS") return new Response(null,{status:204,headers});
    if (origin && origin !== ALLOWED_ORIGIN) return json({error:"Origin not allowed."},403,headers);
    const url = new URL(request.url);
    if (url.pathname === "/upload" && request.method === "POST") {
      const type = request.headers.get("Content-Type") || "";
      const length = Number(request.headers.get("Content-Length") || 0);
      if (!ALLOWED_PREFIXES.some(p=>type.startsWith(p))) return json({error:"Only image and video files are accepted."},415,headers);
      if (!length || length > MAX_FILE_SIZE) return json({error:"Each file must be smaller than 100 MB."},413,headers);
      const filename = safeName(decodeURIComponent(request.headers.get("X-File-Name") || "upload"));
      const key = "submissions/" + new Date().toISOString().slice(0,10) + "/" + crypto.randomUUID() + "_" + filename;
      try {
        await env.MEDIA_BUCKET.put(key, request.body, {
          httpMetadata:{contentType:type},
          customMetadata:{originalName:filename,uploadedAt:new Date().toISOString()}
        });
        return json({ok:true,key},201,headers);
      } catch (e) { return json({error:"R2 upload failed: "+e.message},500,headers); }
    }
    if (url.pathname.startsWith("/admin/media")) {
      if (!(await requireAdmin(request,env))) return json({error:"Administrator authentication failed."},401,headers);
      if (url.pathname === "/admin/media" && request.method === "GET") {
        try {
          const result = await env.MEDIA_BUCKET.list({prefix:"submissions/",limit:1000});
          const items = result.objects.map(o=>({key:o.key,size:o.size,uploadedAt:o.uploaded,contentType:o.httpMetadata?.contentType||o.customMetadata?.contentType||"",name:o.customMetadata?.originalName||o.key.split("/").pop()}));
          return json({items,truncated:result.truncated},200,headers);
        } catch(e) { return json({error:"Could not list R2 submissions: "+e.message},500,headers); }
      }
      if (url.pathname === "/admin/media/file") {
        const key=url.searchParams.get("key")||"";
        if (!key.startsWith("submissions/") || key.includes("..")) return json({error:"Invalid media key."},400,headers);
        if (request.method === "DELETE") {
          try { await env.MEDIA_BUCKET.delete(key); return json({ok:true},200,headers); }
          catch(e) { return json({error:"Could not delete file: "+e.message},500,headers); }
        }
        if (request.method === "GET") {
          const object=await env.MEDIA_BUCKET.get(key);
          if (!object) return json({error:"Media file not found."},404,headers);
          const outHeaders=new Headers(headers);
          object.writeHttpMetadata(outHeaders);
          outHeaders.set("Content-Disposition","inline; filename*=UTF-8''"+encodeURIComponent(object.customMetadata?.originalName||key.split("/").pop()));
          outHeaders.set("Cache-Control","private, no-store");
          return new Response(object.body,{headers:outHeaders});
        }
      }
    }
    return json({error:"Not found."},404,headers);
  }
};
