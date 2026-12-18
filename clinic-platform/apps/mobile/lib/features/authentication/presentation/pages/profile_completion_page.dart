import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/widgets/app_components.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/failure_message.dart';
import '../../../../core/theme/app_theme.dart';
import '../bloc/auth_cubit.dart';
import '../widgets/auth_widgets.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

class ProfileCompletionPage extends StatefulWidget {
  const ProfileCompletionPage({super.key, this.editing = false});
  final bool editing;
  @override
  State<ProfileCompletionPage> createState() => _ProfileCompletionPageState();
}

class _ProfileCompletionPageState extends State<ProfileCompletionPage> {
  final name = TextEditingController(),
      email = TextEditingController(),
      birth = TextEditingController();
  final form = GlobalKey<FormState>();
  DateTime? dateOfBirth;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    final profile = context.read<AuthCubit>().state.profile;
    name.text = profile?.fullName ?? '';
    email.text = profile?.email ?? '';
    dateOfBirth = profile?.dateOfBirth;
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    birth.dispose();
    super.dispose();
  }

  Future<void> save(bool family) async {
    if (busy || !form.currentState!.validate()) return;
    final auth = context.read<AuthCubit>(),
        router = GoRouter.of(context),
        id = auth.state.identity?.id;
    final language = Localizations.localeOf(context).languageCode;
    setState(() => busy = true);
    await auth.complete(
      name.text.trim(),
      email.text.trim().isEmpty ? null : email.text.trim(),
      language,
      dateOfBirth: dateOfBirth,
    );
    if (auth.state.status == AuthStatus.authenticated &&
        auth.state.failure == null &&
        auth.state.identity?.id == id) {
      if (family) {
        // Open the family page on top of where the patient will land, so it
        // has a back button: the profile when editing, home after onboarding.
        router.go(widget.editing ? '/profile' : '/home');
        router.push('/family');
      } else if (widget.editing) {
        router.go('/profile');
      }
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!,
        locale = Localizations.localeOf(context).languageCode;
    birth.text = dateOfBirth == null
        ? ''
        : DateFormat.yMMMd(locale).format(dateOfBirth!);
    return AppScaffold(
      title: '',
      child: BlocBuilder<AuthCubit, AuthState>(
        builder: (context, state) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: AppIconTile(
                icon: PhosphorIconsDuotone.identificationCard,
                size: 72,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              widget.editing ? t.editProfile : t.completeProfile,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(t.completeSubtitle),
            const SizedBox(height: 24),
            if (state.status == AuthStatus.error &&
                state.profile == null &&
                !busy)
              AppErrorView(
                message: failureMessage(t, state.failure),
                retry: context.read<AuthCubit>().retryProfile,
              )
            else
              Form(
                key: form,
                child: Column(
                  children: [
                    AppTextField(
                      controller: name,
                      label: t.fullName,
                      icon: PhosphorIconsBold.user,
                      maxLength: 120,
                      autofillHints: const [AutofillHints.name],
                      validator: (v) =>
                          (v ?? '').trim().length < 2 ? t.nameInvalid : null,
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: email,
                      label: t.email,
                      icon: PhosphorIconsBold.envelopeSimple,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      validator: (v) =>
                          v == null ||
                              v.isEmpty ||
                              RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v)
                          ? null
                          : t.emailInvalid,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: birth,
                      readOnly: true,
                      enabled: !busy,
                      decoration: InputDecoration(
                        labelText: t.dateOfBirthOptional,
                        prefixIcon: Icon(
                          PhosphorIconsBold.cake,
                          size: 20,
                          color: context.palette.secondary,
                        ),
                        suffixIcon: dateOfBirth == null
                            ? Icon(
                                PhosphorIconsBold.calendarBlank,
                                size: 20,
                                color: context.palette.secondary,
                              )
                            : IconButton(
                                tooltip: t.cancel,
                                onPressed: busy
                                    ? null
                                    : () => setState(() => dateOfBirth = null),
                                icon: const Icon(PhosphorIconsBold.x, size: 18),
                              ),
                      ),
                      onTap: () async {
                        final today = DateUtils.dateOnly(DateTime.now());
                        final picked = await showDatePicker(
                          context: context,
                          initialDate:
                              dateOfBirth ??
                              DateTime(today.year - 25, today.month, today.day),
                          firstDate: DateTime(1900),
                          lastDate: today,
                          initialDatePickerMode: DatePickerMode.year,
                        );
                        if (picked != null && mounted) {
                          setState(() => dateOfBirth = picked);
                        }
                      },
                    ),
                    const SizedBox(height: 24),
                    if (state.failure != null) ...[
                      AuthNotice(
                        icon: PhosphorIconsDuotone.warningCircle,
                        tone: AppTone.rose,
                        text: failureMessage(t, state.failure),
                      ),
                      const SizedBox(height: 16),
                    ],
                    AppButton(
                      label: t.save,
                      busy: busy,
                      onPressed: () => save(false),
                    ),
                    const SizedBox(height: 20),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const AppIconTile(
                                icon: PhosphorIconsDuotone.usersThree,
                                tone: AppTone.pink,
                                size: 44,
                              ),
                              const SizedBox(width: 12),
                              Expanded(child: Text(t.registrationFamilyHelp)),
                            ],
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            onPressed: busy ? null : () => save(true),
                            icon: const Icon(
                              PhosphorIconsBold.userPlus,
                              size: 18,
                            ),
                            label: Text(t.saveAndAddFamily),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              onPressed: busy ? null : () => context.read<AuthCubit>().logout(),
              icon: const Icon(PhosphorIconsBold.signOut, size: 18),
              label: Text(t.logout),
            ),
          ],
        ),
      ),
    );
  }
}
