import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/widgets/app_components.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/failure_message.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/usecases/phone_number.dart';
import '../bloc/auth_cubit.dart';
import '../widgets/auth_widgets.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.config});
  final AppConfig config;
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  Timer? timer;
  @override
  void initState() {
    super.initState();
    if (widget.config.developmentPhoneLogin) {
      prefix.text = "+1";
      phone.text = "2025550123";
    }
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  final form = GlobalKey<FormState>();
  final phone = TextEditingController();
  final prefix = TextEditingController(text: '+7');
  @override
  void dispose() {
    timer?.cancel();
    phone.dispose();
    prefix.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return AppScaffold(
      title: '',
      child: BlocConsumer<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state.status == AuthStatus.codeSent) {
            final from = GoRouterState.of(context).uri.queryParameters['from'];
            context.go(
              const ['appointments', 'notifications', 'booking'].contains(from)
                  ? Uri(
                      path: '/otp',
                      queryParameters: GoRouterState.of(
                        context,
                      ).uri.queryParameters,
                    ).toString()
                  : '/otp',
            );
          }
        },
        builder: (context, state) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            const AuthHero(),
            const SizedBox(height: 24),
            Text(t.login, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(t.loginSubtitle),
            if (widget.config.developmentPhoneLogin) ...[
              const SizedBox(height: 12),
              AuthNotice(
                icon: PhosphorIconsDuotone.flask,
                tone: AppTone.violet,
                text: t.demoPhoneHelp,
              ),
            ],
            const SizedBox(height: 24),
            if (!context.read<AuthCubit>().configured) ...[
              AppCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppIconTile(
                      icon: PhosphorIconsDuotone.chatCircleSlash,
                      tone: AppTone.amber,
                      size: 44,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.config.developmentBrowsing
                                ? t.developmentTitle
                                : t.authUnavailable,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          if (widget.config.developmentBrowsing) ...[
                            const SizedBox(height: 8),
                            Text(t.developmentBody),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ] else
              Form(
                key: form,
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 126,
                          child: AppTextField(
                            controller: prefix,
                            label: t.countryCode,
                            keyboardType: TextInputType.phone,
                            maxLength: 4,
                            validator: (value) =>
                                RegExp(
                                  r'^\+[1-9][0-9]{0,2}$',
                                ).hasMatch(value ?? '')
                                ? null
                                : t.phoneInvalid,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AppTextField(
                            controller: phone,
                            label: t.phone,
                            icon: PhosphorIconsBold.phone,
                            keyboardType: TextInputType.phone,
                            autofillHints: const [
                              AutofillHints.telephoneNumberNational,
                            ],
                            validator: (value) =>
                                PhoneNumber.normalize(
                                      prefix.text,
                                      value ?? '',
                                    ) ==
                                    null
                                ? t.phoneInvalid
                                : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (state.failure != null) ...[
                      AuthNotice(
                        icon: PhosphorIconsDuotone.warningCircle,
                        tone: AppTone.rose,
                        text: failureMessage(t, state.failure),
                      ),
                      const SizedBox(height: 16),
                    ],
                    AppButton(
                      label: context.read<AuthCubit>().resendSeconds > 0
                          ? '${t.resendIn} ${context.read<AuthCubit>().resendSeconds} ${t.seconds}'
                          : t.sendCode,
                      icon: context.read<AuthCubit>().resendSeconds > 0
                          ? null
                          : PhosphorIconsBold.arrowRight,
                      busy: state.status == AuthStatus.sending,
                      onPressed: context.read<AuthCubit>().resendSeconds > 0
                          ? null
                          : () {
                              if (form.currentState!.validate()) {
                                context.read<AuthCubit>().send(
                                  PhoneNumber.normalize(
                                    prefix.text,
                                    phone.text,
                                  )!,
                                );
                              }
                            },
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 20),
            const EsiaButton(),
            const SizedBox(height: 12),
            Center(
              child: TextButton.icon(
                onPressed: () => context.go('/home'),
                icon: const Icon(PhosphorIconsBold.eye, size: 18),
                label: Text(t.browseGuest),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
