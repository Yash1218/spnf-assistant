/// UI strings in Marathi and English.
///
/// A plain map rather than flutter_localizations/ARB: there are two languages
/// and ~25 strings, the language switch is a user setting rather than a device
/// locale, and this keeps the whole surface visible in one file for the team
/// member checking the Marathi. Move to ARB if this passes ~100 strings.
///
/// The Marathi is the version that matters — it is what the community sees.
/// Every string here needs a native speaker's review before field visit #1.
class S {
  final String lang;
  const S(this.lang);

  bool get isMarathi => lang == 'mr';

  String _(String mr, String en) => isMarathi ? mr : en;

  String get appName => _('SPNF सहाय्यक', 'SPNF Assistant');
  String get askTab => _('विचारा', 'Ask');
  String get learnTab => _('शिका', 'Learn');
  String get cropHelp => _('नैसर्गिक शेतीतील पीक प्रश्न', 'Natural farming crop question');

  String get askHint => _('तुमचा प्रश्न विचारा…', 'Ask your question…');
  String get send => _('पाठवा', 'Send');
  String get searchHint => _('माहिती शोधा…', 'Search the knowledge base…');

  String get welcomeTitle => _(
      'सुभाष पाळेकर नैसर्गिक शेतीबद्दल विचारा', 'Ask about SPNF');
  String get welcomeBody => _(
        'मराठीत किंवा इंग्रजीत प्रश्न विचारा. मी सुभाष पाळेकर नैसर्गिक शेतीबद्दल मदत करेन.',
        'Ask in Marathi or English. I can help with Subhash Palekar Natural Farming.',
      );

  List<String> get samples => isMarathi
      ? const [
          'जीवामृत म्हणजे काय?',
          'जीवामृत कसे तयार करावे?',
          'बीजामृत कसे वापरावे?',
          'नैसर्गिक शेती कशी सुरू करावी?',
        ]
      : const [
          'What is Jeevamrut?',
          'How do I prepare Jeevamrut?',
          'How is Beejamrut used?',
          'How do I start natural farming?',
        ];

  String get offlineTitle => _('इंटरनेट नाही', 'No internet');
  String get offlineChatBody => _(
        'प्रश्न विचारण्यासाठी इंटरनेट लागते. पण "शिका" विभागातील सर्व माहिती इंटरनेटशिवाय वाचता येते.',
        'Asking a question needs a connection. But everything in the Learn tab works offline.',
      );
  String get offlineBanner =>
      _('ऑफलाइन — फक्त वाचन उपलब्ध', 'Offline — reading only');
  String get goToLearn => _('शिका विभाग उघडा', 'Open Learn');
  String get retry => _('पुन्हा प्रयत्न करा', 'Try again');

  String get thinking => _('विचार करत आहे…', 'Thinking…');
  String get stillWorking => _(
        'अजून चालू आहे, थोडे थांबा',
        'Still working — this can take a moment',
      );
  String get sources => _('संदर्भ', 'Sources');
  String get noResults => _('काही सापडले नाही', 'Nothing found');
  String get contentPending => _(
        'स्रोत तपासलेली माहिती तयार केली जात आहे. सध्या वाचण्यासाठी लेख उपलब्ध नाहीत.',
        'Source-checked learning content is being prepared. No articles are available yet.',
      );
  String get draftPreview => _(
        'विकास चाचणी — अप्रमाणित मसुदे; शेतातील वापरासाठी नाही',
        'Development preview — unverified drafts; not for field use',
      );
  String get clearChat => _('संभाषण पुसा', 'Clear chat');

  // --- Voice input ---
  String get speakNow => _('बोला…', 'Speak now…');
  String get tapToSpeak => _('बोलण्यासाठी दाबा', 'Tap to speak');
  String get voiceMode => _('आवाजाने विचारा', 'Ask by voice');
  String get didNotCatch => _(
        'ऐकू आले नाही. पुन्हा बोला.',
        "I didn't catch that. Please say it again.",
      );
  String get micDenied => _(
        'बोलण्यासाठी माइकची परवानगी हवी. Settings मधून परवानगी द्या.',
        'Microphone permission is needed. Please allow it in Settings.',
      );
  String get sttUnavailable => _(
        'या फोनवर आवाज ओळखण्याची सोय नाही. प्रश्न टाइप करा.',
        'Speech recognition is not available on this phone. Please type instead.',
      );
  String get sttLanguageMissing => _(
        'मराठी आवाज ओळख या फोनवर नाही. इंग्रजीत ऐकण्याचा प्रयत्न केला जाईल.',
        'Marathi speech recognition is not available here. Trying English instead.',
      );
  String get voiceNeedsInternet => _(
        'आवाजाने विचारण्यासाठी इंटरनेट लागते.',
        'Asking by voice needs an internet connection.',
      );

  /// Spoken back before answering, so a user who cannot read still hears
  /// what the app thought they said.
  String youAsked(String question) =>
      isMarathi ? 'आपण विचारले: $question' : 'You asked: $question';

  // --- Text-to-speech ---
  String get listen => _('ऐका', 'Listen');
  String get stopListening => _('थांबवा', 'Stop');
  String get voiceNeedsDownload => _(
        'मराठी आवाज या फोनवर नाही. Settings > General management > Text-to-speech मधून मराठी डाउनलोड करा. तोपर्यंत इंग्रजीत वाचले जाईल.',
        'Marathi voice is not installed on this phone. Download it from Settings > General management > Text-to-speech. Reading in English for now.',
      );
  String get voiceUnavailable => _(
        'या फोनवर वाचून दाखवण्याची सोय उपलब्ध नाही.',
        'Text-to-speech is not available on this phone.',
      );


  String get topicFundamentals => _('मूलभूत माहिती', 'Fundamentals');
  String get topicNaturalInputs => _('नैसर्गिक निविष्ठा', 'Natural Inputs');
  String get topicPractices => _('शेती पद्धती', 'Practices');
  String get topicCrops => _('पीक मार्गदर्शन', 'Crop Guidance');
  String get topicGeneral => _('इतर', 'General');

  String topicLabel(String topic) => switch (topic) {
        'fundamentals' => topicFundamentals,
        'natural-inputs' => topicNaturalInputs,
        'practices' => topicPractices,
        'crops' => topicCrops,
        _ => topicGeneral,
      };
}
