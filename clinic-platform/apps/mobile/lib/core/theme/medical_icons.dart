import 'package:flutter/widgets.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'app_theme.dart';

typedef MedicalIcon = ({IconData icon, AppTone tone});

// Catalog icon keys stored with each specialty in the clinic database.
// When the key is missing or generic (e.g. data synced from 1C), the
// specialty name is used to pick a matching icon and colour.
MedicalIcon specialtyVisual(String key, [Map<String, String>? name]) {
  final byKey = _specialtyKeys[key];
  if (byKey != null) return byKey;
  final words = RegExp(r'[\p{L}]+', unicode: true)
      .allMatches((name?.values.join(' ') ?? '').toLowerCase())
      .map((m) => m[0]!)
      .toList();
  for (final (prefixes, visual) in _specialtyNames) {
    if (words.any((w) => prefixes.any(w.startsWith))) return visual;
  }
  return _defaultSpecialty;
}

const MedicalIcon _defaultSpecialty = (
  icon: PhosphorIconsDuotone.stethoscope,
  tone: AppTone.green,
);

const Map<String, MedicalIcon> _specialtyKeys = {
  'heart': (icon: PhosphorIconsDuotone.heartbeat, tone: AppTone.rose),
  'brain': (icon: PhosphorIconsDuotone.brain, tone: AppTone.violet),
  'eye': (icon: PhosphorIconsDuotone.eye, tone: AppTone.sky),
  'family': (icon: PhosphorIconsDuotone.baby, tone: AppTone.pink),
  'tooth': (icon: PhosphorIconsDuotone.tooth, tone: AppTone.teal),
  'bone': (icon: PhosphorIconsDuotone.bone, tone: AppTone.slate),
  'scan': (icon: PhosphorIconsDuotone.waveform, tone: AppTone.indigo),
  'skin': (icon: PhosphorIconsDuotone.dropHalf, tone: AppTone.amber),
};

const List<(List<String>, MedicalIcon)> _specialtyNames = [
  (
    ['кардио', 'cardio'],
    (icon: PhosphorIconsDuotone.heartbeat, tone: AppTone.rose),
  ),
  (
    ['невро', 'neuro', 'психи', 'psych'],
    (icon: PhosphorIconsDuotone.brain, tone: AppTone.violet),
  ),
  (
    ['офтальм', 'окулист', 'ophthalm', 'eye'],
    (icon: PhosphorIconsDuotone.eye, tone: AppTone.sky),
  ),
  (
    ['педиатр', 'детск', 'pediatr', 'paediatr', 'child'],
    (icon: PhosphorIconsDuotone.baby, tone: AppTone.pink),
  ),
  (
    ['гинеко', 'акушер', 'gynec', 'obstet'],
    (icon: PhosphorIconsDuotone.genderFemale, tone: AppTone.pink),
  ),
  (
    ['стомат', 'зуб', 'dent', 'orthodont'],
    (icon: PhosphorIconsDuotone.tooth, tone: AppTone.teal),
  ),
  (
    ['ортопед', 'травмат', 'ревмат', 'orthop', 'trauma', 'rheumat'],
    (icon: PhosphorIconsDuotone.bone, tone: AppTone.slate),
  ),
  (
    [
      'узи',
      'мрт',
      'кт ',
      'рентген',
      'диагност',
      'ultrasound',
      'mri',
      'x-ray',
      'radiol',
      'diagnost',
    ],
    (icon: PhosphorIconsDuotone.waveform, tone: AppTone.indigo),
  ),
  (
    ['дерматол', 'косметол', 'dermat', 'cosmet'],
    (icon: PhosphorIconsDuotone.dropHalf, tone: AppTone.amber),
  ),
  (
    ['лор', 'отолар', 'ent', 'otorhin', 'otolar'],
    (icon: PhosphorIconsDuotone.ear, tone: AppTone.sky),
  ),
  (
    ['хирург', 'surg'],
    (icon: PhosphorIconsDuotone.firstAidKit, tone: AppTone.rose),
  ),
  (
    ['эндокрин', 'endocrin'],
    (icon: PhosphorIconsDuotone.drop, tone: AppTone.amber),
  ),
  (
    ['гастро', 'gastro'],
    (icon: PhosphorIconsDuotone.pill, tone: AppTone.amber),
  ),
  (
    ['урол', 'нефрол', 'urolog', 'nephrol'],
    (icon: PhosphorIconsDuotone.dropHalfBottom, tone: AppTone.indigo),
  ),
  (['пульмон', 'pulmon'], (icon: PhosphorIconsDuotone.wind, tone: AppTone.sky)),
  (
    ['анализ', 'лаборат', 'laborat', 'lab'],
    (icon: PhosphorIconsDuotone.testTube, tone: AppTone.violet),
  ),
  (['терап', 'therap', 'general'], _defaultSpecialty),
];

MedicalIcon serviceVisual(String category) => switch (category) {
  'diagnostics' => (
    icon: PhosphorIconsDuotone.microscope,
    tone: AppTone.indigo,
  ),
  'procedures' => (icon: PhosphorIconsDuotone.syringe, tone: AppTone.amber),
  'laboratory' => (icon: PhosphorIconsDuotone.testTube, tone: AppTone.violet),
  _ => (icon: PhosphorIconsDuotone.stethoscope, tone: AppTone.teal),
};
