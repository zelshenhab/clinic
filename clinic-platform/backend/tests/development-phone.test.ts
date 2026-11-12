import {it,expect,vi} from 'vitest';
import request from 'supertest';
import type {SupabaseClient} from '@supabase/supabase-js';
import {createApp} from '../src/app.js';
import {developmentPhoneRoutes,developmentSession,demoPhone} from '../src/modules/auth/development-phone.js';
const config={NODE_ENV:'development' as const,DEV_PHONE_LOGIN:'true' as const,PORT:3000,CORS_ORIGINS:'http://localhost:5173',SUPABASE_URL:'http://localhost:54321',SUPABASE_ANON_KEY:'test-public-key',SUPABASE_SERVICE_ROLE_KEY:'test-service-key'};
const clinics={list:async()=>[],get:async()=>({}),settings:async()=>({})};
function app(c:any=config){return createApp(c,clinics,undefined,undefined,undefined,undefined,undefined,developmentPhoneRoutes(c,{} as SupabaseClient));}
it('exposes only the fixed local phone; rejects injected identities and wrong codes before database access',async()=>{
 expect((await request(app()).post('/api/v1/dev-auth/otp').send({phone:demoPhone})).body.data).toEqual({sent:false,development:true});
 expect((await request(app()).post('/api/v1/dev-auth/otp').send({phone:'+19999999999'})).status).toBe(400);
 expect((await request(app()).post('/api/v1/dev-auth/otp').send({phone:demoPhone,user_id:'forged'})).status).toBe(400);
 expect((await request(app()).post('/api/v1/dev-auth/verify').send({phone:demoPhone,code:'000000'})).body.error.code).toBe('OTP_INVALID');
});
it.each(['production','test'])('never exposes demo endpoints in %s even with the flag enabled',async(env)=>{
 expect((await request(app({...config,NODE_ENV:env})).post('/api/v1/dev-auth/otp').send({phone:demoPhone})).status).toBe(404);
});
it('defaults to disabled and ignores forwarded loopback spoofing',async()=>{
 expect((await request(app({...config,DEV_PHONE_LOGIN:undefined})).post('/api/v1/dev-auth/otp').send({phone:demoPhone})).status).toBe(404);
 const router=developmentPhoneRoutes(config,{} as SupabaseClient);
 const guard=(router as any).stack[0].handle;
 expect(()=>guard({socket:{remoteAddress:'203.0.113.5'},headers:{'x-forwarded-for':'127.0.0.1'}},{setHeader:vi.fn()},vi.fn())).toThrow('Resource not found');
});
const user={id:'patient',email:'clinic-local-demo-12025550123@example.invalid',phone:'12025550123',app_metadata:{clinic_local_demo:true}};
function fixture(overrides:any={}){
 const signIn=vi.fn(async()=>({data:{user:{...user,...overrides},session:{access_token:'access',refresh_token:'refresh'}},error:null}));
 const createUser=vi.fn(async()=>({error:null}));
 const limit=vi.fn(async()=>({data:[],error:null}));
 const db={auth:{admin:{createUser}},from:()=>({select:()=>({eq:()=>({eq:()=>({limit})})})})} as unknown as SupabaseClient;
 const client={auth:{signInWithPassword:signIn}} as unknown as SupabaseClient;
 return {db,client,signIn,createUser,limit};
}
it('creates only the dedicated demo patient and returns a real session without changing service-client auth',async()=>{
 const f=fixture();f.signIn.mockResolvedValueOnce({data:{user:null,session:null},error:{code:'invalid_credentials'}} as any);
 expect(await developmentSession(f.db,f.client,'server-only-secret')).toEqual({phone:demoPhone,access_token:'access',refresh_token:'refresh'});
 expect(f.createUser).toHaveBeenCalledWith(expect.objectContaining({phone:demoPhone,email_confirm:true,phone_confirm:true,app_metadata:{clinic_local_demo:true}}));
 expect(f.signIn).toHaveBeenCalledTimes(2);
 expect((f.createUser.mock.calls[0] as any)[0].password).not.toBe('123456');
});
it('refuses unmarked accounts, staff memberships and upstream failures',async()=>{
 const unmarked=fixture({app_metadata:{}});await expect(developmentSession(unmarked.db,unmarked.client,'secret')).rejects.toMatchObject({status:503});
 const staff=fixture();staff.limit.mockResolvedValueOnce({data:[{id:'staff'}],error:null} as any);await expect(developmentSession(staff.db,staff.client,'secret')).rejects.toMatchObject({status:503});
 const down=fixture();down.signIn.mockResolvedValueOnce({data:{user:null,session:null},error:{code:'unexpected_failure'}} as any);await expect(developmentSession(down.db,down.client,'secret')).rejects.toMatchObject({status:503});expect(down.createUser).not.toHaveBeenCalled();
});
