import 'package:flutter/material.dart';
import '../models/video_lesson.dart';
import '../theme.dart';
import 'video_lesson_screen.dart';

class VideoLibrary extends StatelessWidget {
  final String lang, query;
  const VideoLibrary({super.key, required this.lang, required this.query});

  @override
  Widget build(BuildContext context) {
    final lessons = videoLessons.where((v) => v.matches(query)).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(lang == 'mr' ? 'पाहून शिका' : 'Watch and learn',
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(
            lang == 'mr'
                ? 'नैसर्गिक शेतीचे छोटे व्हिडिओ • इंटरनेटशिवाय उपलब्ध'
                : 'Short natural farming lessons • Available offline',
            style: const TextStyle(color: AppTheme.muted)),
        const SizedBox(height: 18),
        if (lessons.isEmpty)
          Padding(
              padding: const EdgeInsets.all(24),
              child: Text(lang == 'mr'
                  ? 'व्हिडिओ सापडला नाही. दुसरा शब्द वापरून पाहा.'
                  : 'No videos found. Try another topic.')),
        for (final lesson in lessons) ...[
          Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) =>
                        VideoLessonScreen(lesson: lesson, lang: lang))),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Stack(alignment: Alignment.center, children: [
                        AspectRatio(
                            aspectRatio: 16 / 9,
                            child: Image.asset(lesson.thumbnail,
                                fit: BoxFit.cover, excludeFromSemantics: true)),
                        const DecoratedBox(
                            decoration: BoxDecoration(
                                color: Colors.black54, shape: BoxShape.circle),
                            child: Padding(
                                padding: EdgeInsets.all(10),
                                child: Icon(Icons.play_arrow_rounded,
                                    size: 40, color: Colors.white))),
                        Positioned(
                            right: 10,
                            bottom: 10,
                            child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                    color: Colors.black87,
                                    borderRadius: BorderRadius.circular(6)),
                                child: Text(lesson.duration,
                                    style:
                                        const TextStyle(color: Colors.white)))),
                      ]),
                      Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(lesson.title(lang),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                            fontWeight: FontWeight.bold)),
                                const SizedBox(height: 6),
                                Text(lesson.description(lang)),
                              ])),
                    ]),
              )),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}
