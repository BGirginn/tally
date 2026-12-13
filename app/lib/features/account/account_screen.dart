import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/components/tally_components.dart';
import '../../core/design/tally_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'account_auth.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key, required this.auth, this.openLocalData});

  final AccountAuth auth;
  final VoidCallback? openLocalData;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  String? _pendingEmail;
  bool _busy = false;
  bool _failed = false;
  bool _resendReady = true;
  Timer? _resend;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _resend?.cancel();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await action();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _sendCode() {
    final email = (_pendingEmail ?? _email.text).trim();
    if (!_resendReady) return;
    if (!RegExp(r'^[^\s@]+@[^\s@]+[.][^\s@]+$').hasMatch(email)) {
      setState(() => _failed = true);
      return;
    }

    unawaited(
      _run(() async {
        await widget.auth.sendEmailCode(email);
        if (!mounted) return;
        _code.clear();
        setState(() {
          _pendingEmail = email;
          _resendReady = false;
        });
        _resend?.cancel();
        _resend = Timer(const Duration(seconds: 60), () {
          if (mounted) setState(() => _resendReady = true);
        });
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;
    final signedIn = widget.auth.accountId != null;
    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(
        title: Text(strings.account, style: TallyTypography.sectionTitle(t)),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: ListView(
              padding: const EdgeInsets.all(TallySpacing.lg),
              shrinkWrap: true,
              children: [
                AppCard(
                  elevated: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: TallyAvatar(
                          name: 'Tally',
                          size: 56,
                          hasStreakRing: signedIn,
                        ),
                      ),
                      const SizedBox(height: TallySpacing.md),
                      if (signedIn)
                        PrimaryButton(
                          label: strings.signOut,
                          expand: true,
                          onPressed: _busy
                              ? null
                              : () => _run(widget.auth.signOut),
                        )
                      else ...[
                        if (_pendingEmail == null) ...[
                          SecondaryButton(
                            label: strings.continueWithApple,
                            onPressed: _busy
                                ? null
                                : () => _run(
                                    () => widget.auth.openProvider(
                                      AccountProvider.apple,
                                    ),
                                  ),
                          ),
                          const SizedBox(height: TallySpacing.xs),
                          SecondaryButton(
                            label: strings.continueWithGoogle,
                            onPressed: _busy
                                ? null
                                : () => _run(
                                    () => widget.auth.openProvider(
                                      AccountProvider.google,
                                    ),
                                  ),
                          ),
                          const SizedBox(height: TallySpacing.md),
                          TextField(
                            controller: _email,
                            enabled: !_busy,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            autocorrect: false,
                            decoration: InputDecoration(
                              labelText: strings.email,
                            ),
                          ),
                          const SizedBox(height: TallySpacing.sm),
                          PrimaryButton(
                            label: strings.sendSignInCode,
                            expand: true,
                            onPressed: _busy || !_resendReady
                                ? null
                                : _sendCode,
                          ),
                        ] else ...[
                          Text(
                            strings.emailCodeHint,
                            style: TallyTypography.body(
                              t,
                              color: t.textSecondary,
                            ),
                          ),
                          const SizedBox(height: TallySpacing.sm),
                          TextField(
                            controller: _code,
                            enabled: !_busy,
                            keyboardType: TextInputType.number,
                            autofillHints: const [AutofillHints.oneTimeCode],
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: InputDecoration(
                              labelText: strings.emailCode,
                            ),
                          ),
                          const SizedBox(height: TallySpacing.sm),
                          PrimaryButton(
                            label: strings.verifySignInCode,
                            expand: true,
                            onPressed: _busy
                                ? null
                                : () => _run(
                                    () => widget.auth.verifyEmailCode(
                                      _pendingEmail!,
                                      _code.text,
                                    ),
                                  ),
                          ),
                          const SizedBox(height: TallySpacing.xs),
                          SecondaryButton(
                            label: strings.resendSignInCode,
                            onPressed: _busy || !_resendReady
                                ? null
                                : _sendCode,
                          ),
                          if (!_resendReady) ...[
                            const SizedBox(height: TallySpacing.xs),
                            Text(
                              strings.waitToResendCode,
                              style: TallyTypography.caption(t),
                            ),
                          ],
                          const SizedBox(height: TallySpacing.xs),
                          SecondaryButton(
                            label: strings.changeSignInEmail,
                            onPressed: _busy
                                ? null
                                : () => setState(() {
                                    _pendingEmail = null;
                                    _failed = false;
                                  }),
                          ),
                        ],
                        if (widget.openLocalData != null) ...[
                          const SizedBox(height: TallySpacing.sm),
                          SecondaryButton(
                            label: strings.openLocalData,
                            onPressed: _busy ? null : widget.openLocalData,
                          ),
                        ],
                      ],
                      if (_busy)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(TallySpacing.sm),
                            child: CircularProgressIndicator(),
                          ),
                        ),
                      if (_failed) ...[
                        const SizedBox(height: TallySpacing.xs),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            strings.accountActionFailed,
                            style: TallyTypography.body(t, color: t.danger),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
