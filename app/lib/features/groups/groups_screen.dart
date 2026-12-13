import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/components/tally_components.dart';
import '../../core/design/tally_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'domain/group_models.dart';
import 'group_controller.dart';
import 'group_detail_screen.dart';

class GroupsScreen extends ConsumerWidget {
  const GroupsScreen({
    super.key,
    this.accountPage,
    this.onBackToPersonal,
    this.bottomNavigationBar,
  });

  final WidgetBuilder? accountPage;
  final VoidCallback? onBackToPersonal;
  final Widget? bottomNavigationBar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(groupsProvider);
    final commands = ref.read(groupsProvider.notifier);
    final strings = AppLocalizations.of(context);
    final localeCode = Localizations.localeOf(context).languageCode;
    final account = accountPage;
    final t = context.tallyTokens;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(
        leading: onBackToPersonal == null
            ? null
            : IconButton(
                onPressed: onBackToPersonal,
                tooltip: strings.navPersonal,
                icon: const Icon(Icons.arrow_back_rounded),
              ),
        title: Text(strings.groups, style: TallyTypography.display(t)),
        actions: [
          if (account != null)
            IconButton(
              onPressed: () =>
                  Navigator.of(context)
                      .push<void>(MaterialPageRoute(builder: account)),
              tooltip: strings.account,
              icon: const Icon(Icons.person_outline_rounded),
            ),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: TallySpacing.contentMaxWidth,
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              TallySpacing.screenH,
              TallySpacing.sm,
              TallySpacing.screenH,
              TallySpacing.scrollBottomClearance,
            ),
            children: [
              PrimaryButton(
                label: strings.createGroup,
                icon: Icons.group_add_outlined,
                expand: true,
                onPressed: () => _createGroup(context, commands),
              ),
              const SizedBox(height: TallySpacing.xs),
              Row(
                children: [
                  Expanded(
                    child: SecondaryButton(
                      label: strings.joinWithCode,
                      icon: Icons.link_rounded,
                      expand: true,
                      onPressed: () => _joinByCode(context, commands),
                    ),
                  ),
                  const SizedBox(width: TallySpacing.xs),
                  Expanded(
                    child: SecondaryButton(
                      label: strings.importGroupTemplate,
                      icon: Icons.download_outlined,
                      expand: true,
                      onPressed: () =>
                          _importTemplate(context, commands, localeCode),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: TallySpacing.md),
              SectionHeader(title: strings.readyGroupTemplates),
              const SizedBox(height: TallySpacing.xs),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final template in v1GroupTemplates)
                      Padding(
                        padding: const EdgeInsets.only(right: TallySpacing.xs),
                        child: TallyChip(
                          label: template.titleForLocale(localeCode),
                          icon: trackerIconFor(
                            keyOrName: template.titleForLocale(localeCode),
                            kind: template.trackers.first.metricKind,
                          ),
                          onTap: () => commands.createGroupFromTemplate(
                            template,
                            localeCode,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: TallySpacing.md),
              if (groups.isEmpty) ...[
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.noGroups,
                        style: TallyTypography.sectionTitle(t),
                      ),
                      const SizedBox(height: TallySpacing.xs),
                      Text(
                        strings.groupsSubtitle,
                        style: TallyTypography.body(t, color: t.textSecondary),
                      ),
                      const SizedBox(height: TallySpacing.md),
                      SecondaryButton(
                        label: strings.trySampleHobbyGroup,
                        icon: Icons.explore_outlined,
                        onPressed: () =>
                            commands.seedSampleHobbyGroup(localeCode),
                      ),
                    ],
                  ),
                ),
              ] else
                for (final group in groups) ...[
                  AppCard(
                    onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => GroupDetailScreen(groupId: group.id),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TallyAvatar(
                          name: group.name,
                          size: 44,
                          hasStreakRing: true,
                        ),
                        const SizedBox(width: TallySpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      group.name,
                                      style: TallyTypography.cardTitle(t),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (group.currentUser != null)
                                    TallyChip(
                                      label: _roleLabel(
                                        strings,
                                        group.currentUser!.role,
                                      ),
                                      compact: true,
                                      selected:
                                          group.currentUser!.role ==
                                          GroupRole.owner,
                                    ),
                                ],
                              ),
                              if (group.description.isNotEmpty) ...[
                                const SizedBox(height: TallySpacing.xs / 2),
                                Text(
                                  group.description,
                                  style: TallyTypography.body(
                                    t,
                                    color: t.textSecondary,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                              const SizedBox(height: TallySpacing.xs),
                              Text(
                                strings.groupSummary(
                                  group.remoteMemberCount ??
                                      group.members.length,
                                  group.remoteTrackerNames.length +
                                      group.trackers.length,
                                ),
                                style: TallyTypography.caption(t),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: TallySpacing.xs),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: t.textSecondary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: TallySpacing.cardGap),
                ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: bottomNavigationBar,
    );
  }

  String _roleLabel(AppLocalizations strings, GroupRole role) => switch (role) {
    GroupRole.owner => strings.roleOwner,
    GroupRole.admin => strings.roleAdmin,
    GroupRole.member => strings.roleMember,
  };

  Future<void> _createGroup(BuildContext context, GroupController commands) =>
      showDialog<void>(
        context: context,
        builder: (_) => _CreateGroupDialog(commands: commands),
      );

  Future<void> _joinByCode(BuildContext context, GroupController commands) =>
      showDialog<void>(
        context: context,
        builder: (_) => _JoinByCodeDialog(commands: commands),
      );

  Future<void> _importTemplate(
    BuildContext context,
    GroupController commands,
    String localeCode,
  ) => showDialog<void>(
    context: context,
    builder: (_) =>
        _ImportTemplateDialog(commands: commands, localeCode: localeCode),
  );
}

class _CreateGroupDialog extends StatefulWidget {
  const _CreateGroupDialog({required this.commands});

  final GroupController commands;

  @override
  State<_CreateGroupDialog> createState() => _CreateGroupDialogState();
}

class _CreateGroupDialogState extends State<_CreateGroupDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;
    return AlertDialog(
      scrollable: true,
      title: Text(strings.createGroup, style: TallyTypography.sectionTitle(t)),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              autofocus: true,
              decoration: InputDecoration(labelText: strings.groupName),
              validator: (value) => (value ?? '').trim().isEmpty
                  ? strings.missingGroupName
                  : null,
            ),
            const SizedBox(height: TallySpacing.sm),
            TextFormField(
              controller: _descController,
              decoration: InputDecoration(labelText: strings.groupDescription),
            ),
          ],
        ),
      ),
      actions: [
        SecondaryButton(
          label: strings.cancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PrimaryButton(
          label: strings.create,
          onPressed: () async {
            if (!_formKey.currentState!.validate()) return;
            final navigator = Navigator.of(context);
            await widget.commands.createGroup(
              name: _nameController.text,
              description: _descController.text,
            );
            if (mounted) navigator.pop();
          },
        ),
      ],
    );
  }
}

Future<void> showInvitePreview(
  BuildContext context,
  GroupController commands,
  String code,
) => showDialog<void>(
  context: context,
  builder: (_) => _JoinByCodeDialog(commands: commands, initialCode: code),
);

class _JoinByCodeDialog extends StatefulWidget {
  const _JoinByCodeDialog({required this.commands, this.initialCode = ''});
  final String initialCode;

  final GroupController commands;

  @override
  State<_JoinByCodeDialog> createState() => _JoinByCodeDialogState();
}

class _JoinByCodeDialogState extends State<_JoinByCodeDialog> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  String? _errorText;
  Group? _previewGroup;
  Timer? _debounce;
  bool _joining = false;
  @override
  void initState() {
    super.initState();
    if (widget.initialCode.isNotEmpty) {
      _codeController.text = widget.initialCode;
      unawaited(_refreshPreview(widget.initialCode));
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _refreshPreview(String raw) async {
    final preview = await widget.commands.previewInviteCode(raw);
    if (!mounted || raw != _codeController.text) return;
    setState(() {
      _previewGroup = preview;
      _errorText = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;
    return AlertDialog(
      scrollable: true,
      title: Text(strings.joinWithCode, style: TallyTypography.sectionTitle(t)),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _codeController,
              autofocus: true,
              decoration: InputDecoration(labelText: strings.inviteCode),
              enabled: !_joining,
              onChanged: (raw) {
                _debounce?.cancel();
                setState(() {
                  _previewGroup = null;
                  _errorText = null;
                });
                _debounce = Timer(
                  const Duration(milliseconds: 350),
                  () => _refreshPreview(raw),
                );
              },
              validator: (value) => (value ?? '').trim().isEmpty
                  ? strings.invalidInviteCode
                  : null,
            ),
            if (_previewGroup != null)
              Padding(
                padding: const EdgeInsets.only(top: TallySpacing.xs),
                child: TallyChip(
                  icon: Icons.group_outlined,
                  selected: true,
                  compact: true,
                  label: strings.invitePreviewLabel(
                    _previewGroup!.name,
                    _previewGroup!.remoteMemberCount ??
                        _previewGroup!.members.length,
                  ),
                ),
              ),
            if (_errorText != null)
              Padding(
                padding: const EdgeInsets.only(top: TallySpacing.xs),
                child: Text(
                  _errorText!,
                  style: TallyTypography.body(t, color: t.danger),
                ),
              ),
          ],
        ),
      ),
      actions: [
        SecondaryButton(
          label: strings.cancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PrimaryButton(
          label: strings.joinTracker,
          onPressed: () async {
            if (!_formKey.currentState!.validate()) return;
            final navigator = Navigator.of(context);
            if (_joining) return;
            setState(() => _joining = true);
            final joined = await widget.commands.joinByInviteCode(
              _codeController.text,
            );
            if (!mounted) return;
            if (joined == null) {
              setState(() {
                _joining = false;
                _errorText = strings.invalidInviteCode;
              });
              return;
            }
            navigator.pop();
          },
        ),
      ],
    );
  }
}

class _ImportTemplateDialog extends StatefulWidget {
  const _ImportTemplateDialog({
    required this.commands,
    required this.localeCode,
  });

  final GroupController commands;
  final String localeCode;

  @override
  State<_ImportTemplateDialog> createState() => _ImportTemplateDialogState();
}

class _ImportTemplateDialogState extends State<_ImportTemplateDialog> {
  final _codeController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final t = context.tallyTokens;
    return AlertDialog(
      scrollable: true,
      title: Text(
        strings.importGroupTemplate,
        style: TallyTypography.sectionTitle(t),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _codeController,
            autofocus: true,
            maxLines: 3,
            decoration: InputDecoration(labelText: strings.templateCodeLabel),
          ),
          if (_errorText != null)
            Padding(
              padding: const EdgeInsets.only(top: TallySpacing.xs),
              child: Text(
                _errorText!,
                style: TallyTypography.body(t, color: t.danger),
              ),
            ),
        ],
      ),
      actions: [
        SecondaryButton(
          label: strings.cancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PrimaryButton(
          label: strings.create,
          onPressed: () async {
            final template = decodeGroupTemplateShareCode(_codeController.text);
            if (template == null) {
              setState(() => _errorText = strings.invalidTemplateCode);
              return;
            }
            final navigator = Navigator.of(context);
            await widget.commands.createGroupFromTemplate(
              template,
              widget.localeCode,
            );
            if (mounted) navigator.pop();
          },
        ),
      ],
    );
  }
}
