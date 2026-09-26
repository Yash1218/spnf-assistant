// Intake only: these prompts collect observations, not diagnoses or treatments.
// Keep this separate from the source-backed article path and its citations.
const CROP = /cotton|soybean|soyabean|pigeon\s*pea|tomato|crop|plant|kapas|kapus|pik(?:a|ala)?\b|काप|सोयाबीन|तूर|टोमॅटो|पिक|पीक|झाड/iu;
const PROBLEM = /\b(?:pests?|insects?|bugs?|disease|damage|yellow\w*|wilting|holes?|infest\w*|kid|keed|rog)\b|कीड|किड|रोग|पिवळ|छिद्र|कुरतड|वाळत|मरगळ/iu;
const DETAIL = /\b(?:leaves|leaf|boll|stem|roots?|yellow\w*|holes?|white|black|green|small|insects?|bugs?|wilting|pests?|aphids?|whitefl\w*|bollworm|paan\w*|pane|pivl\w*|bhok\w*)\b|पान|बोंड|खोड|मुळ|पिवळ|छिद्र|कुरतड|पांढ|काळ|हिरव|लहान|कीड|किड|अळी|मावा|तुडतुडे|दिसत|वाळत/iu;
const OTHER_TOPIC = /jeev|jiv|beej|bij|ghan|mulch|spnf|जीवामृत|जिवामृत|बीजामृत|आच्छादन|नैसर्गिक शेती/iu;

const prompts = {
  mr: 'कोणत्या भागावर काय दिसते—पाने, खोड की बोंडे? किडीचा रंग किंवा आकार आणि दिसणारी लक्षणे सांगा.',
  en: 'What do you see, and where—leaves, stems or bolls? Describe the insect’s colour or size and the visible damage.',
};

export function cropConversation(question, history, lang) {
  const previous = history.at(-1)?.content ?? '';
  const previousQuestion = history.at(-2)?.content ?? '';
  const respondingToIntake = Object.values(prompts).some(prompt => previous.includes(prompt)) &&
    CROP.test(previousQuestion) && PROBLEM.test(previousQuestion);
  // Only an observation or a short follow-up continues intake. An unrelated
  // question, or an explicit new article topic, must go through normal routing.
  if (respondingToIntake && !OTHER_TOPIC.test(question) &&
      (DETAIL.test(question) || /^(?:what next|what should i do|how much|पुढे काय|काय करू|किती|माहित नाही)[?!.।\s]*$/iu.test(question))) {
    return {
      answer: lang === 'mr'
        ? `ही लक्षणे सांगितल्याबद्दल धन्यवाद. केवळ या वर्णनावरून मी कीड निश्चित ओळखू शकत नाही आणि माझ्या सध्याच्या माहितीत या समस्येवरील स्रोत तपासलेला उपचार नाही. स्थानिक कृषी विज्ञान केंद्राला पिकाचे नाव, तुम्ही सांगितलेली लक्षणे, ती कधीपासून दिसतात आणि किती झाडांवर आहेत हे कळवा. शक्य असल्यास त्यांना बाधित भागाचा आणि किडीचा स्पष्ट फोटो दाखवा.`
        : 'Thanks for describing the symptoms. I cannot identify the pest from this description alone, and my current sources do not cover a treatment for this problem. Share the crop name, your observations, when they started and how many plants are affected with your local KVK. If possible, show them clear photos of the affected parts and the insect.',
      needsClarification: false,
      reason: 'crop_source_gap',
    };
  }
  if (!CROP.test(question) || !PROBLEM.test(question)) return null;
  return {
    answer: lang === 'mr'
      ? `पिकावरील समस्येबद्दल थोडी अधिक माहिती घेऊया. ${prompts.mr} माझ्याकडे या समस्येसाठी स्रोत तपासलेला उपचार अद्याप नाही; हे तपशील तज्ज्ञांना समस्या समजावून सांगण्यासाठी उपयोगी पडतील.`
      : `Let's clarify the crop problem. ${prompts.en} I do not yet have a source-checked treatment for this problem; these details will help you explain it to an agriculture expert.`,
    needsClarification: true,
    reason: 'crop_clarification',
  };
}
