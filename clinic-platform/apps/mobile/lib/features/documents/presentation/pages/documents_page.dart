import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../../../core/cancellation/request_cancellation.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/catalog_format.dart';
import '../../../../core/localization/failure_message.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/document_opener.dart';
import '../../../../core/widgets/app_components.dart';
import '../../domain/entities/medical_document.dart';
import '../../domain/repositories/documents_repository.dart';
import '../../../../core/theme/medical_icons.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

MedicalIcon documentVisual(DocumentKind kind) => switch (kind) {
  DocumentKind.report => (
    icon: PhosphorIconsDuotone.stethoscope,
    tone: AppTone.teal,
  ),
  DocumentKind.labResult => (
    icon: PhosphorIconsDuotone.testTube,
    tone: AppTone.violet,
  ),
  DocumentKind.imaging => (
    icon: PhosphorIconsDuotone.scan,
    tone: AppTone.indigo,
  ),
  DocumentKind.prescription => (
    icon: PhosphorIconsDuotone.pill,
    tone: AppTone.amber,
  ),
  DocumentKind.other => (
    icon: PhosphorIconsDuotone.fileText,
    tone: AppTone.slate,
  ),
};

String documentKindLabel(AppLocalizations t, DocumentKind kind) =>
    switch (kind) {
      DocumentKind.report => t.docReport,
      DocumentKind.labResult => t.docLabResult,
      DocumentKind.imaging => t.docImaging,
      DocumentKind.prescription => t.docPrescription,
      DocumentKind.other => t.docOther,
    };

class DocumentsPage extends StatefulWidget {
  const DocumentsPage({
    super.key,
    required this.clinicId,
    required this.timezone,
    required this.documents,
    this.opener = const DocumentOpener(),
  });
  final String clinicId, timezone;
  final DocumentsRepository documents;
  final DocumentOpener opener;
  @override
  State<DocumentsPage> createState() => _DocumentsPageState();
}

// Person filter: null shows everyone, '' the account holder, otherwise a family member id.
class _DocumentsPageState extends State<DocumentsPage> {
  List<MedicalDocument> items = const [];
  FailureKind? failure;
  bool loading = true;
  String? person;
  String? opening;
  RequestCancellation token = RequestCancellation();
  int request = 0;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    token.cancel();
    token = RequestCancellation();
    final current = ++request;
    setState(() {
      loading = true;
      failure = null;
    });
    try {
      final data = await widget.documents.list(widget.clinicId, token);
      if (mounted && current == request) setState(() => items = data);
    } on AppException catch (e) {
      if (mounted && current == request && e.kind != FailureKind.cancelled) {
        setState(() => failure = e.kind);
      }
    } finally {
      if (mounted && current == request) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    token.cancel();
    super.dispose();
  }

  Future<void> open(MedicalDocument document) async {
    final t = AppLocalizations.of(context)!;
    setState(() => opening = document.id);
    try {
      await widget.opener.open(
        await widget.documents.link(widget.clinicId, document.id),
      );
    } on AppException {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(t.documentUnavailable)));
      }
    } finally {
      if (mounted) setState(() => opening = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!,
        locale = Localizations.localeOf(context).languageCode,
        zone = tz.getLocation(widget.timezone);
    final people = <String, String>{
      for (final d in items)
        if (d.familyMemberId != null)
          d.familyMemberId!: d.familyMemberName ?? '',
    };
    final visible = items
        .where((d) => person == null || (d.familyMemberId ?? '') == person)
        .toList();
    final months = <String, List<MedicalDocument>>{};
    for (final d in visible) {
      final local = tz.TZDateTime.from(d.createdAt, zone);
      months
          .putIfAbsent(
            toBeginningOfSentenceCase(
              DateFormat('LLLL y', locale).format(local),
              locale,
            ),
            () => [],
          )
          .add(d);
    }
    return AppScaffold(
      title: t.medicalDocuments,
      child: RefreshIndicator(
        onRefresh: load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTone.teal.background,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Row(
                children: [
                  AppIconTile(
                    icon: PhosphorIconsDuotone.folderSimpleUser,
                    tone: AppTone(Colors.white, AppTone.teal.foreground),
                    size: 48,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      t.documentsIntro,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (people.isNotEmpty) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (id, label) in [
                    (null, t.allDocuments),
                    ('', t.myself),
                    for (final p in people.entries) (p.key, p.value),
                  ])
                    ChoiceChip(
                      showCheckmark: false,
                      label: Text(label),
                      selected: person == id,
                      onSelected: (_) => setState(() => person = id),
                    ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            if (loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: LinearProgressIndicator(),
              ),
            if (failure != null)
              AppErrorView(message: failureMessage(t, failure), retry: load),
            if (!loading && failure == null && visible.isEmpty)
              AppEmptyState(
                title: t.noDocuments,
                icon: PhosphorIconsDuotone.fileText,
              ),
            for (final month in months.entries) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
                child: Text(
                  month.key.toUpperCase(),
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: AppColors.secondary),
                ),
              ),
              for (final d in month.value)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _DocumentCard(
                    document: d,
                    zone: zone,
                    opening: opening == d.id,
                    onOpen: opening == null ? () => open(d) : null,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DocumentCard extends StatelessWidget {
  const _DocumentCard({
    required this.document,
    required this.zone,
    required this.opening,
    this.onOpen,
  });
  final MedicalDocument document;
  final tz.Location zone;
  final bool opening;
  final VoidCallback? onOpen;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!,
        locale = Localizations.localeOf(context).languageCode,
        d = document,
        visual = documentVisual(d.kind);
    return AppCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIconTile(icon: visual.icon, tone: visual.tone, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.title,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        AppBadge(
                          label: documentKindLabel(t, d.kind),
                          tone: visual.tone,
                        ),
                        if (d.familyMemberName != null)
                          AppBadge(
                            label: d.familyMemberName!,
                            tone: AppTone.pink,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    AppMeta(
                      icon: PhosphorIconsBold.calendarBlank,
                      label: DateFormat(
                        'd MMMM y',
                        locale,
                      ).format(tz.TZDateTime.from(d.createdAt, zone)),
                    ),
                    if (d.doctorName.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      AppMeta(
                        icon: PhosphorIconsBold.stethoscope,
                        label: localized(d.doctorName, locale),
                      ),
                    ],
                    const SizedBox(height: 4),
                    AppMeta(
                      icon: d.mimeType == 'application/pdf'
                          ? PhosphorIconsBold.filePdf
                          : PhosphorIconsBold.fileImage,
                      label: d.fileName,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              opening
                  ? const Padding(
                      padding: EdgeInsets.all(10),
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : IconButton(
                      tooltip: t.openDocument,
                      onPressed: onOpen,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.lightBlue,
                        foregroundColor: AppColors.blue,
                      ),
                      icon: const Icon(
                        PhosphorIconsBold.downloadSimple,
                        size: 20,
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
