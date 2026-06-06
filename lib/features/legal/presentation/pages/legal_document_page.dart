import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/legal_text.dart';

class LegalDocumentPage extends StatelessWidget {
  const LegalDocumentPage({
    super.key,
    required this.title,
    required this.sections,
  });

  final String title;
  final List<LegalSection> sections;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(title),
        centerTitle: true,
        titleTextStyle: const TextStyle(
          color: AppColors.black,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        itemCount: sections.length,
        itemBuilder: (context, i) {
          final s = sections[i];
          return Padding(
            padding: EdgeInsets.only(bottom: i == sections.length - 1 ? 0 : 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.heading,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.black,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 10),
                ...s.paragraphs.map(
                  (p) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      p,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.charcoal,
                        height: 1.55,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
