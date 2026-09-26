import test from 'node:test';
import assert from 'node:assert/strict';
import { createAnswerer } from '../src/answer.js';

const answer = createAnswerer({
  farmingMode: () => false,
  search: () => [],
  getProvider: () => { throw new Error('Intake must not invent model advice'); },
  queryLog: { record() {}, print() {} },
});
const examples = [
  ['कापसाच्या झाडाला कीड लागली तर काय करावे', 'पाने पिवळी पडत आहेत', 'mr'],
  ['My cotton has pests. What should I do?', 'Small white insects on the leaves', 'en'],
  ['kapas la kid lagli kay karave', 'pane pivli hot aahet', 'mr'],
];
for (const [question, followUp, lang] of examples) {
  test(`crop intake and useful handoff: ${lang} ${question}`, async () => {
    const first = await answer(question, { lang });
    assert.equal(first.reason, 'crop_clarification');
    assert.equal(first.needsClarification, true);
    assert.equal(first.outOfScope, false);
    assert.deepEqual(first.sources, []);
    const history = [{ role: 'user', content: question }, { role: 'assistant', content: first.answer }];
    const second = await answer(followUp, { lang, history });
    assert.equal(second.reason, 'crop_source_gap');
    assert.equal(second.needsClarification, false);
    assert.match(second.answer, /KVK|कृषी विज्ञान केंद्र/);
    assert.equal(second.model, null);
    for (const next of ['Who won the cricket match?', 'What is Jeevamrut?', 'How do I repair my phone?']) {
      const switched = await answer(next, { lang, history });
      assert.notEqual(switched.reason, 'crop_source_gap');
      assert.notEqual(switched.reason, 'crop_clarification');
    }
  });
}
test('unrelated pest questions and veterinary questions do not enter crop intake', async () => {
  for (const question of ['My dog has bugs', 'My cow has fever', 'My laptop has bugs']) {
    assert.equal((await answer(question, { lang: 'en' })).outOfScope, true);
  }
});
