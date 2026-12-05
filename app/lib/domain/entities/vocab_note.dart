/// Koreksi pribadi untuk satu kata. ID kata tidak berubah karena koreksi ini.
class VocabNote {
  const VocabNote({required this.vocabId, this.meaningOverride, this.readingOverride});

  final String vocabId;
  final String? meaningOverride, readingOverride;

  bool get isEmpty => meaningOverride == null && readingOverride == null;
}
