import test from 'node:test';
import assert from 'node:assert/strict';
import {createAnswerer} from '../src/answer.js';
import {FARMING_PROMPT} from '../src/farming-answer.js';

test('unmatched farming questions and symptom follow-ups reach the model with history', async()=>{
 const calls=[];
 const answer=createAnswerer({farmingMode:()=>true,search:()=>[],queryLog:{record(){}},getProvider:()=>({generate:async p=>{calls.push(p);return {text:'Useful explanation',model:'fixture'};}})});
 for(const question of ['कापसाच्या झाडाला कीड लागली तर काय करावे','How should I plan irrigation?','What is intercropping?']) {
  const r=await answer(question,{lang:'mr'});
  assert.equal(r.answerMode,'farming');assert.equal(r.outOfScope,false);assert.deepEqual(r.sources,[]);
 }
 const history=[{role:'user',content:'Cotton has pests'},{role:'assistant',content:'What symptoms do you see?'}];
 await answer('Small white insects under leaves',{lang:'en',history});
 assert.deepEqual(calls.at(-1).history,history);
 assert.equal(calls.at(-1).system,FARMING_PROMPT);
});
test('drafts cannot become references in broader farming mode',async()=>{
 let prompt;
 const answer=createAnswerer({farmingMode:()=>true,search:()=>[{id:'draft',score:99,reviewStatus:'draft'}],queryLog:{record(){}},getProvider:()=>({generate:async p=>{prompt=p;return {text:'Explanation'};}})});
 await answer('Explain farming');
 assert.deepEqual(JSON.parse(prompt.userContent).articles,[]);
});
