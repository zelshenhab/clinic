import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/cancellation/request_cancellation.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/failure_message.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_components.dart';
import '../../../../core/theme/medical_icons.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../domain/entities/family_member.dart';
import '../../domain/repositories/family_repository.dart';

String relationshipLabel(AppLocalizations t, FamilyRelationship value) =>
    switch (value) {
      FamilyRelationship.child => t.relationChild,
      FamilyRelationship.spouse => t.relationSpouse,
      FamilyRelationship.parent => t.relationParent,
      FamilyRelationship.sibling => t.relationSibling,
      FamilyRelationship.other => t.relationOther,
    };

MedicalIcon relationshipVisual(FamilyRelationship value) => switch (value) {
  FamilyRelationship.child => (
    icon: PhosphorIconsDuotone.baby,
    tone: AppTone.pink,
  ),
  FamilyRelationship.spouse => (
    icon: PhosphorIconsDuotone.heart,
    tone: AppTone.rose,
  ),
  FamilyRelationship.parent => (
    icon: PhosphorIconsDuotone.user,
    tone: AppTone.violet,
  ),
  FamilyRelationship.sibling => (
    icon: PhosphorIconsDuotone.users,
    tone: AppTone.sky,
  ),
  FamilyRelationship.other => (
    icon: PhosphorIconsDuotone.userCircle,
    tone: AppTone.slate,
  ),
};

int _age(DateTime birth) {
  final now = DateTime.now();
  var years = now.year - birth.year;
  if (now.month < birth.month ||
      (now.month == birth.month && now.day < birth.day)) {
    years--;
  }
  return years;
}

class FamilyPage extends StatefulWidget {
  const FamilyPage({super.key, required this.family});
  final FamilyRepository family;
  @override
  State<FamilyPage> createState() => _FamilyPageState();
}

class _FamilyPageState extends State<FamilyPage> {
  List<FamilyMember> members = const [];
  FailureKind? failure;
  bool loading = true;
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
      final data = await widget.family.list(token);
      if (mounted && current == request) setState(() => members = data);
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

  Future<void> edit([FamilyMember? member]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => FamilyMemberForm(family: widget.family, member: member),
    );
    if (saved == true && mounted) await load();
  }

  Future<void> remove(FamilyMember member) async {
    final t = AppLocalizations.of(context)!;
    if (!await confirmationDialog(
      context,
      title: t.removeFamilyMemberTitle,
      body: t.removeFamilyMemberBody,
      confirm: t.removeFamilyMember,
    )) {
      return;
    }
    try {
      await widget.family.remove(member.id);
    } on AppException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(failureMessage(t, e.kind))));
      }
    }
    if (mounted) await load();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!,
        locale = Localizations.localeOf(context).languageCode;
    return AppScaffold(
      title: t.familyMembers,
      child: RefreshIndicator(
        onRefresh: load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTone.pink.background,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Row(
                children: [
                  AppIconTile(
                    icon: PhosphorIconsDuotone.usersThree,
                    tone: AppTone(Colors.white, AppTone.pink.foreground),
                    size: 48,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      t.familyMembersHelp,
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
            const SizedBox(height: 20),
            if (loading)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: LinearProgressIndicator(),
              ),
            if (failure != null)
              AppErrorView(message: failureMessage(t, failure), retry: load),
            if (!loading && failure == null && members.isEmpty)
              AppEmptyState(
                title: t.noFamilyMembers,
                body: t.familyEmptyBody,
                icon: PhosphorIconsDuotone.usersThree,
              ),
            for (final m in members)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _MemberCard(
                  member: m,
                  locale: locale,
                  onEdit: () => edit(m),
                  onRemove: () => remove(m),
                ),
              ),
            const SizedBox(height: 8),
            if (!loading && failure == null)
              AppButton(
                label: t.addFamilyMember,
                icon: PhosphorIconsBold.userPlus,
                onPressed: () => edit(),
              ),
          ],
        ),
      ),
    );
  }
}

class _MemberCard extends StatelessWidget {
  const _MemberCard({
    required this.member,
    required this.locale,
    required this.onEdit,
    required this.onRemove,
  });
  final FamilyMember member;
  final String locale;
  final VoidCallback onEdit, onRemove;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!,
        visual = relationshipVisual(member.relationship),
        initials = member.fullName
            .split(RegExp(r'\s+'))
            .where((p) => p.isNotEmpty)
            .take(2)
            .map((p) => p.characters.first.toUpperCase())
            .join();
    return AppCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 4, 14),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: visual.tone.background,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  initials,
                  style: TextStyle(
                    color: visual.tone.foreground,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      member.fullName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AppBadge(
                          label: relationshipLabel(t, member.relationship),
                          tone: visual.tone,
                        ),
                        if (member.dateOfBirth != null)
                          AppMeta(
                            icon: PhosphorIconsBold.cake,
                            label:
                                '${t.yearsOld(_age(member.dateOfBirth!))} · ${DateFormat('d MMM y', locale).format(member.dateOfBirth!)}',
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<bool>(
                icon: const Icon(
                  PhosphorIconsBold.dotsThreeVertical,
                  color: AppColors.secondary,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                onSelected: (remove) => remove ? onRemove() : onEdit(),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: false,
                    child: Row(
                      children: [
                        const Icon(PhosphorIconsBold.pencilSimple, size: 18),
                        const SizedBox(width: 10),
                        Text(t.edit),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: true,
                    child: Row(
                      children: [
                        const Icon(
                          PhosphorIconsBold.trash,
                          size: 18,
                          color: AppColors.danger,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          t.removeFamilyMember,
                          style: const TextStyle(color: AppColors.danger),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FamilyMemberForm extends StatefulWidget {
  const FamilyMemberForm({super.key, required this.family, this.member});
  final FamilyRepository family;
  final FamilyMember? member;
  @override
  State<FamilyMemberForm> createState() => _FamilyMemberFormState();
}

class _FamilyMemberFormState extends State<FamilyMemberForm> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.member?.fullName);
  late FamilyRelationship relationship =
      widget.member?.relationship ?? FamilyRelationship.child;
  late DateTime? birth = widget.member?.dateOfBirth;
  bool busy = false;
  FailureKind? failure;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() {
      busy = true;
      failure = null;
    });
    try {
      final member = widget.member;
      if (member == null) {
        await widget.family.add(name.text, relationship, birth);
      } else {
        await widget.family.update(member.id, name.text, relationship, birth);
      }
      if (mounted) Navigator.pop(context, true);
    } on AppException catch (e) {
      if (mounted) setState(() => failure = e.kind);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!,
        locale = Localizations.localeOf(context).languageCode;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.member == null ? t.addFamilyMember : t.editFamilyMember,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 20),
            AppTextField(
              controller: name,
              label: t.fullName,
              maxLength: 120,
              autofillHints: const [AutofillHints.name],
              validator: (value) =>
                  (value ?? '').trim().length < 2 ? t.nameInvalid : null,
            ),
            const SizedBox(height: 20),
            Text(t.relationship, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in FamilyRelationship.values)
                  ChoiceChip(
                    avatar: Icon(
                      relationshipVisual(r).icon,
                      size: 18,
                      color: relationship == r
                          ? Colors.white
                          : relationshipVisual(r).tone.foreground,
                    ),
                    showCheckmark: false,
                    label: Text(relationshipLabel(t, r)),
                    selected: relationship == r,
                    onSelected: busy
                        ? null
                        : (_) => setState(() => relationship = r),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            InkWell(
              borderRadius: BorderRadius.circular(AppRadius.control),
              onTap: busy
                  ? null
                  : () async {
                      final now = DateTime.now(),
                          today = DateTime(now.year, now.month, now.day);
                      final chosen = await showDatePicker(
                        context: context,
                        initialDate: birth ?? today,
                        firstDate: DateTime(1900),
                        lastDate: today,
                      );
                      if (chosen != null && mounted) {
                        setState(() => birth = chosen);
                      }
                    },
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: t.dateOfBirthOptional,
                  prefixIcon: const Icon(
                    PhosphorIconsBold.cake,
                    color: AppColors.secondary,
                  ),
                  suffixIcon: birth == null
                      ? null
                      : IconButton(
                          tooltip: t.clearDate,
                          icon: const Icon(PhosphorIconsBold.x, size: 18),
                          onPressed: busy
                              ? null
                              : () => setState(() => birth = null),
                        ),
                ),
                isEmpty: birth == null,
                child: birth == null
                    ? null
                    : Text(
                        DateFormat('d MMMM y', locale).format(birth!),
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
              ),
            ),
            if (failure != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  failureMessage(t, failure),
                  style: const TextStyle(color: AppColors.danger),
                ),
              ),
            const SizedBox(height: 24),
            AppButton(label: t.save, busy: busy, onPressed: save),
          ],
        ),
      ),
    );
  }
}
