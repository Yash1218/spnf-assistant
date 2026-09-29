class VideoLesson {
  final String id, titleEn, titleMr, descriptionEn, descriptionMr;
  final int seconds;
  final String? articleId;
  const VideoLesson(this.id, this.titleEn, this.titleMr, this.seconds,
      this.articleId, this.descriptionEn, this.descriptionMr);
  String title(String lang) => lang == 'mr' ? titleMr : titleEn;
  String description(String lang) =>
      lang == 'mr' ? descriptionMr : descriptionEn;
  String get asset => 'assets/videos/$id.mp4';
  String get thumbnail => 'assets/videos/$id.jpg';
  String get duration =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  bool matches(String query) {
    final text =
        '$titleEn $titleMr $descriptionEn $descriptionMr $id'.toLowerCase();
    return query
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .every((word) => text.contains(word));
  }
}

const videoLessons = <VideoLesson>[
  VideoLesson(
      'jeevamrut-intro',
      'Jeevamrut · Introduction',
      'जीवामृत · ओळख',
      46,
      'jeevamrut',
      'Ingredients, mixing and an introduction to soil application.',
      'साहित्य, मिश्रण आणि जमिनीत वापरण्याची ओळख.'),
  VideoLesson(
      'jeevamrut-preparation',
      'Jeevamrut · Preparation',
      'जीवामृत · तयार करण्याची पद्धत',
      52,
      'jeevamrut',
      'Watch the materials and mixing sequence for this liquid natural farming input.',
      'या द्रवरूप नैसर्गिक निविष्ठेचे साहित्य आणि मिश्रणाची क्रमवार माहिती पाहा.'),
  VideoLesson(
      'beejamrut-intro',
      'Beejamrut · Introduction',
      'बीजामृत · ओळख',
      51,
      'beejamrut',
      'An introduction to seed treatment before sowing.',
      'पेरणीपूर्वी बियाण्यांवर प्रक्रिया करण्याची ओळख.'),
  VideoLesson(
      'beejamrut-preparation',
      'Beejamrut · Preparation',
      'बीजामृत · तयार करण्याची पद्धत',
      108,
      'beejamrut',
      'Materials and preparation of a natural seed treatment.',
      'नैसर्गिक बीजप्रक्रियेसाठी लागणारे साहित्य आणि तयारी.'),
  VideoLesson(
      'mulching',
      'Mulching · Soil cover',
      'आच्छादन · मातीचे संरक्षण',
      87,
      'acchadana',
      'Explore covering soil with crop residues and other mulch materials.',
      'पीक अवशेष आणि इतर साहित्य वापरून माती झाकण्याची माहिती.'),
  VideoLesson(
      'wafsa',
      'Wafsa',
      'वाफसा',
      85,
      null,
      'A clip introducing Wafsa, with additional natural-input preparation visuals.',
      'वाफशाची ओळख आणि नैसर्गिक निविष्ठांच्या तयारीची दृश्ये असलेला व्हिडिओ.'),
];
