import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.90.1';
const headers = { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Headers': 'authorization, apikey, content-type, x-client-info' };
Deno.serve(async (req: Request) => {
 if(req.method==='OPTIONS') return new Response('ok',{headers});
 if(req.method!=='POST') return Response.json({error:'Method not allowed'},{status:405,headers});
 const token=req.headers.get('Authorization')?.replace(/^Bearer\s+/i,'');
 if(!token) return Response.json({error:'Sign in first'},{status:401,headers});
 const admin=createClient(Deno.env.get('SUPABASE_URL')!,Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,{auth:{persistSession:false,autoRefreshToken:false}});
 const {data:{user},error}=await admin.auth.getUser(token);
 if(error || !user) return Response.json({error:'Invalid session'},{status:401,headers});
 // No user id is accepted from the request body; the validated token identifies the account.
 const logout=await admin.auth.admin.signOut(token,'global');
 if(logout.error) return Response.json({error:'Could not revoke sessions'},{status:500,headers});
 const deleted=await admin.auth.admin.deleteUser(user.id);
 if(deleted.error) return Response.json({error:'Could not delete account'},{status:500,headers});
 return Response.json({success:true},{headers});
});
