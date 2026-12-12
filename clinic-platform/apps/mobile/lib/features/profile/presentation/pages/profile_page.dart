import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/widgets/app_components.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/failure_message.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../authentication/presentation/bloc/auth_cubit.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) => ListView(
        padding: scrollInsets(
          context,
          const EdgeInsets.fromLTRB(20, 12, 20, 24),
        ),
        children: [
          Text(t.profile, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 20),
          if (!state.signedIn) ...[
            AppEmptyState(
              title: t.signInProfile,
              body: t.signInProfileBody,
              icon: PhosphorIconsDuotone.userCircle,
            ),
            const SizedBox(height: 20),
            AppButton(label: t.login, onPressed: () => context.push('/login')),
          ] else ...[
            _ProfileHeader(state: state),
            const SizedBox(height: 16),
            if (state.failure != null)
              AppErrorView(
                message: failureMessage(t, state.failure),
                retry: context.read<AuthCubit>().retryProfile,
              ),
          ],
          const SizedBox(height: 4),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              children: [
                if (state.signedIn) ...[
                  _MenuItem(
                    icon: PhosphorIconsDuotone.fileText,
                    tone: AppTone.blue,
                    title: t.medicalDocuments,
                    onTap: () => context.push('/documents'),
                  ),
                  _MenuItem(
                    icon: PhosphorIconsDuotone.usersThree,
                    tone: AppTone.pink,
                    title: t.familyMembers,
                    onTap: () => context.push('/family'),
                  ),
                ],
                _MenuItem(
                  icon: PhosphorIconsDuotone.gearSix,
                  tone: AppTone.slate,
                  title: t.settings,
                  onTap: () => context.push('/settings'),
                ),
                _MenuItem(
                  icon: PhosphorIconsDuotone.hospital,
                  tone: AppTone.teal,
                  title: t.switchClinic,
                  onTap: () => context.push('/clinics'),
                  last: true,
                ),
              ],
            ),
          ),
          if (state.signedIn) ...[
            const SizedBox(height: 20),
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.danger,
                minimumSize: const Size.fromHeight(52),
              ),
              icon: const Icon(PhosphorIconsBold.signOut, size: 20),
              onPressed: () async {
                if (await confirmationDialog(
                      context,
                      title: t.logoutTitle,
                      body: t.logoutBody,
                      confirm: t.logout,
                    ) &&
                    context.mounted) {
                  await context.read<AuthCubit>().logout();
                }
              },
              label: Text(t.logout),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.state});
  final AuthState state;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!,
        name = state.profile?.fullName ?? '',
        initials = name
            .split(RegExp(r'\s+'))
            .where((p) => p.isNotEmpty)
            .take(2)
            .map((p) => p.characters.first.toUpperCase())
            .join();
    return AppCard(
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  gradient: AppColors.heroGradient,
                  shape: BoxShape.circle,
                ),
                child: initials.isEmpty
                    ? const Icon(
                        PhosphorIconsBold.user,
                        color: Colors.white,
                        size: 28,
                      )
                    : Text(
                        initials,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 6),
                    AppMeta(
                      icon: PhosphorIconsBold.phone,
                      label: state.identity!.phone,
                    ),
                    if (state.profile?.email != null) ...[
                      const SizedBox(height: 4),
                      AppMeta(
                        icon: PhosphorIconsBold.envelopeSimple,
                        label: state.profile!.email!,
                      ),
                    ],
                    if (state.profile?.dateOfBirth != null) ...[
                      const SizedBox(height: 4),
                      AppMeta(
                        icon: PhosphorIconsBold.cake,
                        label:
                            '${t.dateOfBirth}: ${DateFormat.yMMMd(Localizations.localeOf(context).languageCode).format(state.profile!.dateOfBirth!)}',
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46)),
              onPressed: () => context.push('/profile/edit'),
              icon: const Icon(PhosphorIconsBold.pencilSimple, size: 18),
              label: Text(t.editProfile),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.tone,
    required this.title,
    required this.onTap,
    this.last = false,
  });
  final IconData icon;
  final AppTone tone;
  final String title;
  final VoidCallback onTap;
  final bool last;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: AppIconTile(icon: icon, tone: tone, size: 40),
        title: Text(title),
        trailing: Icon(
          PhosphorIconsBold.caretRight,
          size: 16,
          color: context.palette.secondary,
        ),
        onTap: onTap,
      ),
      if (!last) const Divider(indent: 56),
    ],
  );
}
