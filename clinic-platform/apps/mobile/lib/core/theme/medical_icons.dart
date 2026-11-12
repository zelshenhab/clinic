import 'package:flutter/widgets.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'app_theme.dart';

typedef MedicalIcon = ({IconData icon, AppTone tone});

// Catalog icon keys stored with each specialty in the clinic database.
MedicalIcon specialtyVisual(String key) => switch (key) {
  'heart' => (icon: PhosphorIconsDuotone.heartbeat, tone: AppTone.rose),
  'brain' => (icon: PhosphorIconsDuotone.brain, tone: AppTone.violet),
  'eye' => (icon: PhosphorIconsDuotone.eye, tone: AppTone.sky),
  'family' => (icon: PhosphorIconsDuotone.baby, tone: AppTone.pink),
  'tooth' => (icon: PhosphorIconsDuotone.tooth, tone: AppTone.teal),
  'bone' => (icon: PhosphorIconsDuotone.bone, tone: AppTone.slate),
  'scan' => (icon: PhosphorIconsDuotone.waveform, tone: AppTone.indigo),
  'skin' => (icon: PhosphorIconsDuotone.dropHalf, tone: AppTone.amber),
  _ => (icon: PhosphorIconsDuotone.stethoscope, tone: AppTone.green),
};

MedicalIcon serviceVisual(String category) => switch (category) {
  'diagnostics' => (
    icon: PhosphorIconsDuotone.microscope,
    tone: AppTone.indigo,
  ),
  'procedures' => (icon: PhosphorIconsDuotone.syringe, tone: AppTone.amber),
  'laboratory' => (icon: PhosphorIconsDuotone.testTube, tone: AppTone.violet),
  _ => (icon: PhosphorIconsDuotone.stethoscope, tone: AppTone.teal),
};
