import test from 'node:test';
import assert from 'node:assert/strict';
// No live credentials or audio uploads in these contract tests.
process.env.GROQ_API_KEY='fixture';
delete process.env.GROQ_TRANSCRIBE_MODEL;
const {transcribeMarathi}=await import('../src/transcribe.js');
test('Marathi transcription uses full Whisper, explicit language and preserves recognised text',async()=>{
 const original=globalThis.fetch;
 try {
  globalThis.fetch=async(url,options)=>{
   assert.equal(options.body.get('model'),'whisper-large-v3');
   assert.equal(options.body.get('language'),'mr');
   assert.match(options.body.get('prompt'),/जीवामृत/);
   assert.equal(options.body.get('file').type,'audio/wav');
   assert.ok(options.signal);
   return new Response(JSON.stringify({text:'जीवामृत कसे तयार करावे?'}),{status:200});
  };
  const result=await transcribeMarathi(Buffer.from('RIFF0000WAVEaudio'),'question.wav');
  assert.equal(result.text,'जीवामृत कसे तयार करावे?');
 } finally {globalThis.fetch=original;}
});
test('existing AAC clients remain supported and English keeps its language',async()=>{
 const original=globalThis.fetch;
 try {
  globalThis.fetch=async(url,options)=>{
   assert.equal(options.body.get('file').type,'audio/mp4');
   assert.equal(options.body.get('language'),'en');
   return new Response(JSON.stringify({text:'Different question'}),{status:200});
  };
  const result=await transcribeMarathi(Buffer.from('AAC fixture'),'question.m4a','en');
  assert.equal(result.text,'Different question');
 } finally {globalThis.fetch=original;}
});
