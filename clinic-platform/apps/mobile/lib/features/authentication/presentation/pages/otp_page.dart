import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/app_components.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/failure_message.dart';
import '../../../../core/theme/app_theme.dart';
import '../bloc/auth_cubit.dart';
import '../widgets/auth_widgets.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

class OtpPage extends StatefulWidget {
  const OtpPage({super.key});
  @override
  State<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends State<OtpPage> {
  final code = TextEditingController();
  final form = GlobalKey<FormState>();
  Timer? timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final auth = context.read<AuthCubit>();
    return AppScaffold(
      title: '',
      child: BlocBuilder<AuthCubit, AuthState>(
        builder: (context, state) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            const SizedBox(height: 8),
            const Align(
              alignment: Alignment.centerLeft,
              child: AppIconTile(
                icon: PhosphorIconsDuotone.chatCircleDots,
                size: 72,
              ),
            ),
            const SizedBox(height: 24),
            Text(t.otpTitle, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(t.otpSubtitle),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  PhosphorIconsBold.phone,
                  size: 16,
                  color: context.palette.secondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    state.phone,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: () => context.go('/login'),
                  child: Text(t.changePhone),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Form(
              key: form,
              child: TextFormField(
                controller: code,
                keyboardType: TextInputType.number,
                maxLength: 6,
                autofocus: true,
                textAlign: TextAlign.center,
                autofillHints: const [AutofillHints.oneTimeCode],
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 12,
                  color: context.palette.text,
                ),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: '••••••',
                  hintStyle: TextStyle(
                    fontSize: 28,
                    letterSpacing: 12,
                    color: context.palette.border,
                  ),
                  semanticCounterText: t.otpCode,
                  contentPadding: const EdgeInsets.symmetric(vertical: 20),
                ),
                validator: (value) =>
                    RegExp(r'^[0-9]{6}$').hasMatch(value ?? '')
                    ? null
                    : t.otpInvalidInput,
              ),
            ),
            const SizedBox(height: 16),
            if (state.failure != null) ...[
              AuthNotice(
                icon: PhosphorIconsDuotone.warningCircle,
                tone: AppTone.rose,
                text: failureMessage(t, state.failure),
              ),
              const SizedBox(height: 16),
            ],
            AppButton(
              label: t.verify,
              icon: PhosphorIconsBold.shieldCheck,
              busy: state.status == AuthStatus.verifying,
              onPressed: state.status == AuthStatus.sending
                  ? null
                  : () {
                      if (form.currentState!.validate()) auth.verify(code.text);
                    },
            ),
            const SizedBox(height: 12),
            Center(
              child: TextButton.icon(
                onPressed:
                    auth.resendSeconds == 0 &&
                        state.status != AuthStatus.sending &&
                        state.status != AuthStatus.verifying
                    ? () => auth.send(state.phone)
                    : null,
                icon: Icon(
                  auth.resendSeconds > 0
                      ? PhosphorIconsBold.timer
                      : PhosphorIconsBold.arrowClockwise,
                  size: 18,
                ),
                label: Text(
                  auth.resendSeconds > 0
                      ? '${t.resendIn} ${auth.resendSeconds} ${t.seconds}'
                      : t.resend,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
