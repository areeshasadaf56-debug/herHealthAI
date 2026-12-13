import 'dart:convert';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:file_picker/file_picker.dart';
import '../l10n/app_text.dart';
import '../l10n/language_switch.dart';
import '../l10n/language_provider.dart';
import '../theme/app_theme.dart';
import '../theme/botanical.dart';
import '../models/health_profile.dart';
import '../providers/cycle_provider.dart';
import '../services/health_profile_service.dart';
import '../services/ai_service.dart';
import '../services/chat_nav_hints.dart';
import '../services/chat_profile_updates.dart';
import '../services/safety_filter.dart';
import '../services/support_resources.dart';
import '../utils/app_dates.dart';
import '../widgets/premium_lock.dart';
import '../widgets/micro_interactions.dart';
import 'package:url_launcher/url_launcher.dart';
import 'health_diary_screen.dart';
import 'sign_in_screen.dart';

// ---- Saheli chat colours, drawn from the app-wide design tokens so the
// chat matches the rest of the app (redesign phase 2). Kept as local
// names so the screen's widgets read the same as before.
const Color _cBg = Colors.transparent; // botanical page backdrop shows
const Color _cClay = AppColors.plum; // primary accent (send, links)
const Color _cClaySoft = AppColors.lavender; // soft tint
const Color _cUserBubble = AppColors.blushPink; // user turn bubble
const Color _cText = AppColors.textPrimary;
const Color _cMuted = AppColors.textSecondary;
const Color _cBorder = AppColors.cardBorder;
const Color _cWhite = AppColors.paper;

class _ChatSession {
  final String sessionId;
  final List<ConversationEntry> entries;
  _ChatSession(this.sessionId, this.entries);

  DateTime get lastActivity => entries.last.timestamp;

  String get title {
    final firstUser = entries.firstWhere(
      (e) => e.role == 'user',
      orElse: () => entries.first,
    );
    final text = firstUser.message.trim();
    if (text.isEmpty) return 'New chat';
    return text.length > 40 ? '${text.substring(0, 40)}…' : text;
  }
}

class AiCheckinScreen extends StatefulWidget {
  final void Function(String tabName)? onNavigateToTab;

  const AiCheckinScreen({super.key, this.onNavigateToTab});

  @override
  State<AiCheckinScreen> createState() => _AiCheckinScreenState();
}

class _AiCheckinScreenState extends State<AiCheckinScreen> {
  /// Saheli replies the user marked as helpful (this session).
  final Set<DateTime> _likedReplies = {};

  final HealthProfileService _profileService = HealthProfileService();
  final AiService _aiService = AiService();
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  HealthProfile? _profile;
  final List<ConversationEntry> _messages = [];
  String _currentSessionId = '';
  bool _loading = true;
  bool _sending = false;
  bool _showCrisisBanner = false;
  bool _showMedicalEmergencyBanner = false;
  // Suggestion banner shown above the input ("Take me to PCOS / Endo / Diary").
  ChatNavHint? _navHint;
  String? _errorText;

  /// Today's free chats are used up: show the Premium card, not Retry.
  bool _chatLimited = false;
  bool _needsSignIn = false;

  /// True right after a send failed, so the "Retry" affordance appears
  /// and the user's text + attachment (restored into the input) can be
  /// sent again without retyping (task 1.7).
  bool _sendFailed = false;

  // --- Language ---
  // Derived from the app-wide LanguageProvider (the fixed "EN | اردو"
  // pill at the top of every screen) instead of a separate in-screen
  // toggle. One switch now controls the whole app AND what language
  // Saheli replies in; the class name is kept because the language
  // flag is threaded through many screen methods below.
  String _language = 'en';

  // --- Voice input (speech-to-text) ---
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _speechAvailable = false;
  bool _listening = false;

  // --- File/image attachment ---
  PlatformFile? _pendingAttachment;
  bool _pickingFile = false;

  // --- Enter-to-send on desktop/web ---
  final FocusNode _inputFocusNode = FocusNode();

  static const _openingGreeting =
      "Hi -- I'm here to check in on how you've really been. Take your "
      "time, there's no rush. How have you been feeling lately, overall?";

  @override
  void initState() {
    super.initState();
    _loadInitialState();
    _initSpeech();
    // Live profile updates: a diary entry saved in the Health Diary or
    // a privacy toggle flipped in Data & Privacy reaches this tab (even
    // while it's parked behind the shell's IndexedStack) through the
    // service's shared notifier.
    _profileService.profileUpdated.addListener(_onExternalProfileUpdate);
  }

  void _onExternalProfileUpdate() {
    if (!mounted) return;
    final updated = _profileService.profileUpdated.value;
    if (updated == null) return;
    if (_profile == null || updated.userId != _profile!.userId) {
      return; // no doc yet / another account's document
    }
    // Chat messages are independent in-memory state and are NOT reset
    // here -- only the profile document the updates/privacy come from.
    setState(() => _profile = updated);
  }

  @override
  void dispose() {
    _profileService.profileUpdated.removeListener(_onExternalProfileUpdate);
    _inputController.dispose();
    _scrollController.dispose();
    _inputFocusNode.dispose();
    if (_listening) _speech.stop();
    super.dispose();
  }

  /// Sets up the 2speech recognizer. On Flutter web this uses the
  /// browser's built-in Web Speech API -- it works in Chrome/Edge but
  /// isn't supported in every browser, hence the availability check.
  Future<void> _initSpeech() async {
    final available = await _speech.initialize(
      onError: (err) {
        if (!mounted) return;
        setState(() {
          _listening = false;
          _errorText = 'Voice input error: ${err.errorMsg}';
        });
      },
      onStatus: (status) {
        if (!mounted) return;
        if (status == 'done' || status == 'notListening') {
          setState(() => _listening = false);
        }
      },
    );
    if (mounted) setState(() => _speechAvailable = available);
  }

  Future<void> _toggleListening() async {
    if (!_speechAvailable) {
      setState(
        () => _errorText =
            'Voice input isn\'t available in this browser. Try Chrome or Edge.',
      );
      return;
    }

    if (_listening) {
      await _speech.stop();
      setState(() => _listening = false);
      return;
    }

    setState(() {
      _listening = true;
      _errorText = null;
    });

    await _speech.listen(
      onResult: (result) {
        setState(() {
          // Live-update the text field as words are recognized; final
          // punctuation/casing cleanup is left to the user before send.
          _inputController.text = result.recognizedWords;
          _inputController.selection = TextSelection.collapsed(
            offset: _inputController.text.length,
          );
        });
      },
      // Task 6.2: listenOptions replaces the deprecated localeId
      // parameter (same value, same defaults for the rest).
      listenOptions: stt.SpeechListenOptions(
        localeId: _language == 'ur' ? 'ur_PK' : 'en_US',
      ),
    );
  }

  /// Opens the file/image picker and stages the result as a pending
  /// attachment shown above the input bar (sent along with the next
  /// message, or removable before then).
  Future<void> _pickAttachment() async {
    if (_pickingFile) return;
    setState(() => _pickingFile = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          'png',
          'jpg',
          'jpeg',
          'gif',
          'webp',
          'pdf',
          'doc',
          'docx',
          'txt',
        ],
        withData: true, // needed on web to get raw bytes
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      if (file.bytes == null) {
        setState(() => _errorText = 'Could not read that file. Try again.');
        return;
      }
      // Keep uploads reasonably small -- large base64 payloads can time
      // out the /chat request or exceed the backend's body-size limit.
      const maxBytes = 8 * 1024 * 1024; // 8 MB
      if (file.bytes!.length > maxBytes) {
        setState(
          () => _errorText = tr('{file} is too large (max 8 MB).', {
            'file': file.name,
          }),
        );
        return;
      }
      setState(() {
        _pendingAttachment = file;
        _errorText = null;
      });
    } finally {
      if (mounted) setState(() => _pickingFile = false);
    }
  }

  void _removeAttachment() {
    setState(() => _pendingAttachment = null);
  }

  String _mimeTypeFor(String fileName) {
    final ext = fileName.toLowerCase().split('.').last;
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      case 'pdf':
        return 'application/pdf';
      case 'doc':
        return 'application/msword';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      default:
        return 'text/plain';
    }
  }

  List<_ChatSession> _sessionsFrom(HealthProfile p) {
    final grouped = <String, List<ConversationEntry>>{};
    for (final e in p.conversationLog) {
      final key = e.sessionId ?? 'legacy';
      grouped.putIfAbsent(key, () => []).add(e);
    }
    final sessions = grouped.entries
        .map((e) => _ChatSession(e.key, e.value))
        .toList();
    sessions.sort((a, b) => b.lastActivity.compareTo(a.lastActivity));
    return sessions;
  }

  Future<void> _loadInitialState() async {
    final profile = await _profileService.loadProfile();
    if (!mounted) return;

    final sessions = _sessionsFrom(profile);
    setState(() {
      _profile = profile;
      if (sessions.isNotEmpty) {
        _currentSessionId = sessions.first.sessionId;
        _messages.addAll(sessions.first.entries);
      } else {
        _startFreshSession();
      }
      _loading = false;
    });
  }

  void _startFreshSession() {
    _currentSessionId = DateTime.now().millisecondsSinceEpoch.toString();
    _messages.clear();
    _messages.add(
      ConversationEntry(
        timestamp: DateTime.now(),
        role: 'assistant',
        message: tr(_openingGreeting),
        sessionId: _currentSessionId,
      ),
    );
    _navHint = null;
    _showCrisisBanner = false;
    _showMedicalEmergencyBanner = false;
  }

  void _startNewChat() {
    setState(_startFreshSession);
  }

  /// Bottom sheet with the AI privacy toggles (AI can read my diary /
  /// AI remembers past conversations). Same profile settings as
  /// Settings > Data & Privacy, surfaced in-screen because this is where
  /// chat behavior changes when they're flipped off.
  void _openPrivacySheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => _PrivacySheet(
        initialProfile: _profile!,
        service: _profileService,
        onProfileUpdated: (updated) {
          if (!mounted) return;
          setState(() => _profile = updated);
        },
      ),
    );
  }

  void _openHistory() {
    final sessions = _sessionsFrom(_profile!);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetContext).size.height * 0.75,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        tr('Chats'),
                        style: AppTextStyles.sans(
                          size: 16,
                          weight: FontWeight.w700,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _startNewChat();
                        },
                        child: Row(
                          children: [
                            Icon(Icons.add, size: 16, color: AppColors.primary),
                            const SizedBox(width: 4),
                            Text(
                              tr('New chat'),
                              style: AppTextStyles.sans(
                                size: 13,
                                weight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: sessions.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            tr('No past chats yet.'),
                            style: AppTextStyles.sans(
                              size: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          itemCount: sessions.length,
                          itemBuilder: (context, index) {
                            final s = sessions[index];
                            final isActive = s.sessionId == _currentSessionId;
                            return ListTile(
                              onTap: () {
                                Navigator.pop(sheetContext);
                                setState(() {
                                  _currentSessionId = s.sessionId;
                                  _messages
                                    ..clear()
                                    ..addAll(s.entries);
                                  _navHint = null;
                                });
                              },
                              leading: Icon(
                                Icons.chat_bubble_outline,
                                size: 18,
                                color: isActive
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                              ),
                              title: Text(
                                s.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.sans(
                                  size: 13,
                                  weight: isActive
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isActive
                                      ? AppColors.primary
                                      : AppColors.textPrimary,
                                ),
                              ),
                              subtitle: Text(
                                _formatDate(s.lastActivity),
                                style: AppTextStyles.sans(
                                  size: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatDate(DateTime d) => formatShortDate(d);

  /// Stands in for the canned crisis turn when it is resent as context.
  static const String _crisisContextNote =
      '[Earlier I shared crisis-support resources with you.]';

  ConversationEntry _withoutCrisisBoilerplate(ConversationEntry entry) {
    if (entry.role != 'assistant' ||
        !looksLikeCrisisBoilerplate(entry.message)) {
      return entry;
    }
    return ConversationEntry(
      timestamp: entry.timestamp,
      role: entry.role,
      message: _crisisContextNote,
      sessionId: entry.sessionId,
    );
  }

  Future<void> _sendMessage() async {
    final text = _inputController.text.trim();
    final attachment = _pendingAttachment;
    if ((text.isEmpty && attachment == null) || _sending) return;

    _inputController.clear();
    setState(() {
      _sending = true;
      _errorText = null;
      _needsSignIn = false;
      _chatLimited = false;
      _sendFailed = false;
      _navHint = null;
      _pendingAttachment = null;
      // Client-side safety net (task 4.4): when the user's own words
      // contain crisis signals, show the support banner IMMEDIATELY --
      // without waiting for the server round-trip, and even if the
      // request fails. The backend's crisis_concern flag still triggers
      // the banner independently below.
      if (containsCrisisSignal(text)) _showCrisisBanner = true;
    });

    // Live privacy at send time: the profile the request is built from
    // is the latest COMMITTED one, so a toggle flipped while an earlier
    // turn was in flight takes effect on this very message instead of
    // one message late (task 1.4).
    final committedProfile = _profileService.profileUpdated.value;
    if (committedProfile != null &&
        committedProfile.userId == (_profile?.userId ?? '')) {
      _profile = committedProfile;
    }

    // The backend accepts at most 10 history entries per request, so only
    // send the most recent ones (otherwise long chats fail with a 422).
    final allHistory = List<ConversationEntry>.from(_messages);
    final rawHistory = _profile!.privacySettings.aiMemoryEnabled
        ? (allHistory.length > 10
              ? allHistory.sublist(allHistory.length - 10)
              : allHistory)
        : <ConversationEntry>[];

    // Drop the canned crisis wording from the context we resend. It is
    // stored as a normal assistant turn, and models copy it: the next
    // innocent question ("how have I been feeling this week?") would come
    // back as helplines instead of an answer. The exchange itself is
    // kept, and a message that IS a crisis disclosure still sends the
    // real history untouched.
    final historyForRequest = containsCrisisSignal(text)
        ? rawHistory
        : rawHistory.map(_withoutCrisisBoilerplate).toList();

    final profileContext = _buildProfileContext();

    // If there's no typed text but there is an attachment, still show
    // something sensible in the chat bubble.
    final displayText = text.isNotEmpty ? text : '📎 ${attachment!.name}';

    final userEntry = ConversationEntry(
      timestamp: DateTime.now(),
      role: 'user',
      message: displayText,
      sessionId: _currentSessionId,
    );
    setState(() => _messages.add(userEntry));
    _scrollToBottom();

    try {
      final result = await _aiService.sendMessage(
        message: text,
        history: historyForRequest,
        profileContext: profileContext,
        language: _language,
        attachment: attachment == null
            ? null
            : ChatAttachment(
                fileName: attachment.name,
                mimeType: _mimeTypeFor(attachment.name),
                base64Data: base64Encode(attachment.bytes!),
              ),
      );

      final assistantEntry = ConversationEntry(
        timestamp: DateTime.now(),
        role: 'assistant',
        message: result.reply,
        sessionId: _currentSessionId,
      );

      // The user's turn is only saved once it was actually answered. A
      // failed send used to stay in the saved history AND be restored
      // to the input box, so Retry left the same message there twice.
      await _profileService.appendConversationEntry(
        'user',
        displayText,
        sessionId: _currentSessionId,
      );
      await _profileService.appendConversationEntry(
        'assistant',
        result.reply,
        sessionId: _currentSessionId,
      );

      if (!mounted) return;
      // Commit the reply to the UI FIRST. Applying the AI's profile
      // updates happens afterwards in its own contained step, so a
      // malformed structured payload can never swallow the answer the
      // user is waiting for (task 1.7).
      setState(() {
        _messages.add(assistantEntry);
        _navHint =
            chatNavHintForTab(result.suggestedTab) ??
            detectChatNavHint(userText: text, replyText: result.reply);
        if (result.crisisConcern) _showCrisisBanner = true;
        if (result.medicalEmergencyConcern) _showMedicalEmergencyBanner = true;
        _sending = false;
      });
      _scrollToBottom();

      await _applyProfileUpdates(result.profileUpdates);
    } catch (e) {
      if (!mounted) return;
      // Restore exactly what the user was sending, so a failed send can
      // be retried (button below, or just pressing send) without
      // retyping (task 1.7).
      _inputController.text = text;
      setState(() {
        // The text is back in the input box, so drop the unanswered
        // bubble instead of showing it twice after a retry.
        _messages.remove(userEntry);
        _sending = false;
        _needsSignIn = e is AuthRequiredException;
        _chatLimited = e is ChatLimitException;
        _sendFailed = true;
        _pendingAttachment = attachment;
        _errorText = e is AuthRequiredException
            ? e.message
            : e is ChatServerException
            ? e.message
            : "Couldn't reach the check-in assistant. Please check "
                  'your internet connection and try again.';
      });
    }
  }

  /// Applies the AI's structured profile updates -- allow-listed and
  /// type-checked by chat_profile_updates.dart -- and offers an Undo
  /// snackbar afterwards. Any failure here is contained: the reply is
  /// already on screen and the user's own data is never at risk.
  Future<void> _applyProfileUpdates(Map<String, dynamic>? rawUpdates) async {
    if (rawUpdates == null || rawUpdates.isEmpty) return;
    final updates = sanitizeChatProfileUpdates(rawUpdates);
    if (updates == null) return;

    final previous = _profileService.profileUpdated.value ?? _profile;
    if (previous == null) return; // no snapshot to undo with
    try {
      final updated = await _profileService.updateProfile(
        (p) => applyChatProfileUpdates(p, updates),
      );
      if (!mounted) return;
      setState(() => _profile = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Saheli updated your health profile.'),
          action: SnackBarAction(
            label: tr('Undo'),
            onPressed: () => _undoProfileUpdates(previous),
          ),
        ),
      );
    } catch (e) {
      debugPrint('ai profile update failed: $e');
      // Reflect whatever state the service actually committed, if any.
      if (!mounted) return;
      final committed = _profileService.profileUpdated.value;
      if (committed != null) setState(() => _profile = committed);
    }
  }

  /// Undo: restores exactly the three sections the AI was allowed to
  /// touch, keeping any unrelated changes made in the meantime.
  Future<void> _undoProfileUpdates(HealthProfile previous) async {
    try {
      final restored = await _profileService.updateProfile(
        (p) => p.copyWith(
          lifestyle: previous.lifestyle,
          mentalHealth: previous.mentalHealth,
          reproductiveHistory: previous.reproductiveHistory,
        ),
      );
      if (!mounted) return;
      setState(() => _profile = restored);
    } catch (e) {
      debugPrint('profile update undo failed: $e');
    }
  }

  Map<String, dynamic> _buildProfileContext() {
    final p = _profile!;
    final cycle = context.read<CycleProvider>().cycleData;

    final ctx = <String, dynamic>{
      'demographics': {
        'age_yrs': p.demographics.ageYrs,
        'marital_status': p.demographics.maritalStatus,
      },
      'lifestyle': p.lifestyle.toJson(),
      'mental_health': p.mentalHealth.toJson(),
      'reproductive_history': {
        'cycle_regularity': p.reproductiveHistory.cycleRegularity,
        'current_contraception_method':
            p.reproductiveHistory.currentContraceptionMethod,
      },
      'pcos_history_count': p.pcosHistory.length,
      'latest_pcos_result': p.pcosHistory.isNotEmpty
          ? p.pcosHistory.last.prediction
          : null,
      'cycle': cycle.hasPeriodData
          ? {
              // Task 3.2: cycle context is omitted (empty map) while no
              // period start is recorded -- no invented day numbers or
              // phases go to the assistant.
              'current_cycle_day': cycle.getCurrentCycleDay(),
              'phase': cycle.getPhase(),
              'days_until_next_period': cycle.daysUntilNextPeriod(),
            }
          : const <String, dynamic>{},
    };

    if (p.privacySettings.aiCanAccessDiary && p.diaryEntries.isNotEmpty) {
      final recent = p.diaryEntries.length > 5
          ? p.diaryEntries.sublist(p.diaryEntries.length - 5)
          : p.diaryEntries;
      ctx['recent_diary_entries'] = recent
          .map(
            (d) => {
              'date': d.date.toIso8601String(),
              'mood': d.mood,
              'symptom_tags': d.symptomTags,
              'text': d.text,
            },
          )
          .toList();
    }

    return ctx;
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    // One app-wide switch (the fixed EN | اردو pill) drives both this
    // screen's UI language and what language Saheli replies in.
    _language = context.watch<LanguageProvider>().code;

    return ColoredBox(
      color: _cBg,
      child: SafeArea(
        child: Column(
          children: [
            _topBar(),
            if (_showMedicalEmergencyBanner) _medicalEmergencyBanner(),
            if (_showCrisisBanner) _crisisBanner(),
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                itemCount:
                    _messages.length +
                    (_showStarters ? 1 : 0) +
                    (_sending ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index < _messages.length) {
                    return _messageBubble(_messages[index]);
                  }
                  if (_showStarters && index == _messages.length) {
                    return _starterChips();
                  }
                  return _typingBubble();
                },
              ),
            ),
            if (_navHint != null) _navHintBanner(_navHint!),
            if (_errorText != null)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Text(
                  _errorText!,
                  style: AppTextStyles.sans(
                    size: 12,
                    color: AppColors.periodRed,
                  ),
                ),
              ),
            if (_needsSignIn)
              TextButton(
                onPressed: _goToSignIn,
                child: Text(
                  'Sign in again',
                  style: AppTextStyles.sans(
                    size: 13,
                    weight: FontWeight.w600,
                    color: _cClay,
                  ),
                ),
              ),
            // Task 1.7: after a failed send the user's text and
            // attachment are back in the input -- this just re-sends
            // them as-is.
            if (_chatLimited && _errorText != null)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 4, 16, 4),
                child: PremiumLockCard(
                  icon: Icons.spa_rounded,
                  title: 'Unlimited chats with Saheli',
                  message:
                      'Premium removes the daily limit, so Saheli is there '
                      'whenever you need her.',
                ),
              ),
            if (_sendFailed &&
                _errorText != null &&
                !_needsSignIn &&
                !_chatLimited)
              Padding(
                padding: const EdgeInsets.only(left: 16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _sending ? null : _sendMessage,
                    icon: Icon(Icons.refresh, size: 18, color: _cClay),
                    label: Text(
                      'Retry',
                      style: AppTextStyles.sans(
                        size: 13,
                        weight: FontWeight.w600,
                        color: _cClay,
                      ),
                    ),
                  ),
                ),
              ),
            if (_pendingAttachment != null) _attachmentChip(),
            _inputBar(),
          ],
        ),
      ),
    );
  }

  /// Starter prompts on a fresh chat, stacked under Saheli's hello as in
  /// the design. One tap sends the prompt; "Ask anything" just opens the
  /// keyboard. They vanish after the first exchange.
  bool get _showStarters => _messages.length <= 1 && !_sending;

  static const _starters = <(IconData, String, String?)>[
    (
      Icons.spa_outlined,
      'PCOS guidance',
      'Can you give me some guidance on PCOS?',
    ),
    (
      Icons.water_drop_outlined,
      'Period tips',
      'Do you have any tips for my period?',
    ),
    (
      Icons.self_improvement_outlined,
      'Self-care advice',
      'Can you suggest some self-care for today?',
    ),
    (Icons.chat_bubble_outline_rounded, 'Ask anything…', null),
  ];

  Widget _starterChips() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 6),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (icon, label, prompt) in _starters)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: _cWhite,
                  shape: StadiumBorder(
                    side: BorderSide(color: AppColors.cardBorder),
                  ),
                  elevation: 1,
                  shadowColor: AppColors.plum.withValues(alpha: 0.12),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () {
                      if (_sending) return;
                      if (prompt == null) {
                        _inputFocusNode.requestFocus();
                        return;
                      }
                      _inputController.text = tr(prompt);
                      _sendMessage();
                    },
                    child: SizedBox(
                      width: 190,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Icon(icon, size: 18, color: AppColors.plum),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                tr(label),
                                style: AppTextStyles.sans(
                                  size: 13,
                                  weight: FontWeight.w500,
                                  color: _cText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _topBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                // AI privacy controls, right where the AI operates: opens
                // a bottom sheet with the same toggles as Settings >
                // Data & Privacy (what Saheli may remember / read).
                tooltip: tr('AI privacy controls'),
                onPressed: _openPrivacySheet,
                icon: const Icon(Icons.shield_outlined),
                color: _cMuted,
                iconSize: 20,
              ),
              IconButton(
                tooltip: tr('Past chats'),
                onPressed: _openHistory,
                icon: const Icon(Icons.history_rounded),
                color: _cMuted,
                iconSize: 20,
              ),
              IconButton(
                tooltip: tr('New chat'),
                onPressed: _startNewChat,
                icon: const Icon(Icons.add_comment_outlined),
                color: _cMuted,
                iconSize: 20,
              ),
              const Spacer(),
              // The reply language follows this switch.
              const LanguageSwitch(),
              const SizedBox(width: 4),
            ],
          ),
          // Centred lotus, name and tagline, as in the design.
          const LotusMark(size: 38),
          const SizedBox(height: 4),
          Text(
            tr('Saheli'),
            style: AppTextStyles.serif(
              size: 26,
              weight: FontWeight.w600,
              color: AppColors.plum,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            tr('Your AI Health Companion'),
            style: AppTextStyles.sans(size: 12, color: _cMuted),
          ),
        ],
      ),
    );
  }

  Widget _medicalEmergencyBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.periodRed.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.periodRed.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning_rounded, size: 18, color: AppColors.periodRed),
              const SizedBox(width: 8),
              Text(
                'This may need urgent medical care',
                style: AppTextStyles.sans(
                  size: 13,
                  weight: FontWeight.w700,
                  color: AppColors.periodRed,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'What you\'ve described could be a medical emergency. Please '
            'seek in-person medical attention now -- an emergency room or '
            'urgent care -- rather than continuing to rely on this chat.',
            style: AppTextStyles.sans(
              size: 12,
              color: AppColors.textSecondary,
            ).copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _crisisBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.periodRed.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.periodRed.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.favorite, size: 16, color: AppColors.periodRed),
              const SizedBox(width: 8),
              Text(
                tr('You matter, and support is available'),
                style: AppTextStyles.sans(
                  size: 12.5,
                  weight: FontWeight.w700,
                  color: AppColors.periodRed,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            tr(
              'If things feel like too much right now, please consider '
              'reaching out to a crisis helpline in your area, or to '
              'someone you trust.',
            ),
            style: AppTextStyles.sans(
              size: 12,
              color: AppColors.textSecondary,
            ).copyWith(height: 1.5),
          ),
          ..._crisisResourceRows(),
        ],
      ),
    );
  }

  /// Tappable rows for the vetted support resources (task 4.4). Each
  /// opens in the system browser; a failed launch falls back to a
  /// SnackBar that still shows the URL, so the resource is never
  /// unreachable.
  List<Widget> _crisisResourceRows() {
    return kCrisisSupportResources.map((resource) {
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => _launchSupportResource(resource),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: Row(
              children: [
                Icon(Icons.open_in_new, size: 13, color: AppColors.periodRed),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    tr(resource.label),
                    style: AppTextStyles.sans(
                      size: 11,
                      color: AppColors.periodRed,
                    ).copyWith(fontStyle: FontStyle.italic),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }).toList();
  }

  Future<void> _launchSupportResource(SupportResource resource) async {
    // Capture across the await (same pattern as the privacy screen).
    final messenger = ScaffoldMessenger.of(context);
    final uri = Uri.tryParse(resource.url);
    if (uri == null) return;
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (launched) return;
    } catch (_) {
      // Fall through to the SnackBar fallback below.
    }
    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          tr("Couldn't open the link. Visit {url} in your browser.", {
            'url': resource.url,
          }),
        ),
      ),
    );
  }

  Widget _messageBubble(ConversationEntry entry) {
    final isUser = entry.role == 'user';
    if (isUser) {
      return Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.76,
          ),
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: _cUserBubble,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _cBorder),
          ),
          child: Text(
            entry.message,
            style: AppTextStyles.sans(size: 13.5, color: _cText),
          ),
        ),
      );
    }

    // Claude-style assistant turn: plain, unhurried text on the paper
    // background under a small star + name row -- no boxed bubble, so
    // longer replies read like a letter instead of a chat app.
    final stamp = formatTime(entry.timestamp).toLowerCase();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Saheli's lotus avatar
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.paper,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.highlight.withValues(alpha: 0.6),
              ),
            ),
            child: const Center(
              child: LotusMark(size: 20, color: AppColors.plum),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              decoration: BoxDecoration(
                color: AppColors.paper,
                borderRadius: const BorderRadiusDirectional.only(
                  topEnd: Radius.circular(18),
                  bottomStart: Radius.circular(18),
                  bottomEnd: Radius.circular(18),
                  topStart: Radius.circular(6),
                ).resolve(Directionality.of(context)),
                border: Border.all(color: _cBorder),
                boxShadow: AppShadows.soft,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        tr('Saheli'),
                        style: AppTextStyles.sans(
                          size: 11.5,
                          weight: FontWeight.w700,
                          color: AppColors.plum,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        stamp,
                        style: AppTextStyles.sans(size: 11, color: _cMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    entry.message,
                    style: AppTextStyles.sans(
                      size: 14,
                      color: _cText,
                    ).copyWith(height: 1.55),
                  ),
                  const SizedBox(height: 4),
                  // Copy flips to "Copied"; the heart pops and buzzes.
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CopyFlipButton(text: entry.message, color: _cMuted),
                      PopLikeButton(
                        key: ValueKey('like-${entry.timestamp}'),
                        liked: _likedReplies.contains(entry.timestamp),
                        size: 17,
                        label: 'Helpful',
                        onChanged: (v) => setState(() {
                          if (v) {
                            _likedReplies.add(entry.timestamp);
                          } else {
                            _likedReplies.remove(entry.timestamp);
                          }
                        }),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Clears the dead session and opens Sign In (no half-logged-in limbo).
  Future<void> _goToSignIn() async {
    final provider = context.read<CycleProvider>();
    final navigator = Navigator.of(context);
    await provider.clearSession();
    if (!mounted) return;
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const SignInScreen()),
      (route) => false,
    );
  }

  Widget _typingBubble() {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: _cWhite,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _cBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _TypingDots(),
            const SizedBox(width: 9),
            Text(
              tr('Saheli is thinking…'),
              style: AppTextStyles.sans(size: 12, color: _cMuted),
            ),
          ],
        ),
      ),
    );
  }

  void _openNavHint(ChatNavHint hint) {
    if (hint.target == 'diary') {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const HealthDiaryScreen()));
    } else if (widget.onNavigateToTab != null) {
      widget.onNavigateToTab!(hint.target);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Open the ${hint.labelEn} tab to check this out'),
        ),
      );
    }
    setState(() => _navHint = null);
  }

  /// Pop-up pinned just above the input bar, e.g. "Take me to PCOS".
  Widget _navHintBanner(ChatNavHint hint) {
    final isUr = _language == 'ur';
    final color = hint.color;
    return Directionality(
      textDirection: isUr ? TextDirection.rtl : TextDirection.ltr,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 6),
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
        decoration: BoxDecoration(
          color: _cWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.5)),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.15),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(hint.icon, size: 18, color: color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    tr('Take me to {place}?', {'place': tr(hint.labelEn)}),
                    style: AppTextStyles.sans(
                      size: 13,
                      weight: FontWeight.w700,
                      color: _cText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tr(hint.reasonEn),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.sans(size: 11.5, color: _cMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: () => _openNavHint(hint),
              style: ElevatedButton.styleFrom(
                backgroundColor: _cClay,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Take me there',
                style: AppTextStyles.sans(
                  size: 12,
                  weight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
            IconButton(
              tooltip: tr('Dismiss'),
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.close_rounded, size: 18, color: _cMuted),
              onPressed: () => setState(() => _navHint = null),
            ),
          ],
        ),
      ),
    );
  }

  Widget _attachmentChip() {
    final file = _pendingAttachment!;
    final isImage = _mimeTypeFor(file.name).startsWith('image/');
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _cClaySoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _cClay.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(
            isImage ? Icons.image_outlined : Icons.insert_drive_file_outlined,
            size: 16,
            color: _cClay,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              file.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.sans(size: 12.5, weight: FontWeight.w600),
            ),
          ),
          GestureDetector(
            onTap: _removeAttachment,
            child: Icon(Icons.close, size: 16, color: _cMuted),
          ),
        ],
      ),
    );
  }

  /// Intercepts the hardware Enter key on desktop/web so it sends the
  /// message instead of inserting a newline. Shift+Enter still inserts
  /// a newline for multi-line messages.
  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final isEnter =
        event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter;
    if (!isEnter) return KeyEventResult.ignored;

    final shiftHeld = HardwareKeyboard.instance.isShiftPressed;
    if (shiftHeld) return KeyEventResult.ignored; // allow newline

    _sendMessage();
    return KeyEventResult.handled;
  }

  Widget _inputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      color: _cBg,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        decoration: BoxDecoration(
          color: _cWhite,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: _cBorder),
          boxShadow: [
            BoxShadow(
              // Claude's composer floats on a soft default shadow, no
              // hard outline only.
              color: _cClay.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            IconButton(
              onPressed: _pickingFile ? null : _pickAttachment,
              icon: _pickingFile
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.add),
              color: _cMuted,
              iconSize: 20,
              tooltip: tr('Attach a photo or document'),
            ),
            Expanded(
              child: Focus(
                onKeyEvent: _handleKey,
                child: TextField(
                  controller: _inputController,
                  focusNode: _inputFocusNode,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  textDirection: _language == 'ur'
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  style: AppTextStyles.sans(size: 13.5, color: _cText),
                  onSubmitted: (_) => _sendMessage(),
                  decoration: InputDecoration(
                    hintText: _listening
                        ? tr('Listening…')
                        : tr('Message Saheli…'),
                    hintStyle: AppTextStyles.sans(size: 13, color: _cMuted),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ),
            IconButton(
              onPressed: _toggleListening,
              icon: Icon(
                _listening ? Icons.mic_rounded : Icons.mic_none_rounded,
              ),
              color: _listening ? _cClay : _cMuted,
              iconSize: 20,
              tooltip: _speechAvailable
                  ? (_listening ? tr('Stop recording') : tr('Voice message'))
                  : tr('Voice input not available in this browser'),
            ),
            _sending
                ? const SizedBox(
                    width: 36,
                    height: 36,
                    child: Padding(
                      padding: EdgeInsets.all(8),
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : IconButton(
                    onPressed: _sendMessage,
                    tooltip: tr('Send'),
                    icon: const Icon(Icons.send_rounded),
                    color: Colors.white,
                    iconSize: 18,
                    style: IconButton.styleFrom(
                      backgroundColor: _cClay,
                      shape: const CircleBorder(),
                      padding: const EdgeInsets.all(11),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

/// Claude-style "thinking" indicator: three softly pulsing terracotta dots.
class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            // Stagger: dot i peaks slightly after the previous one.
            final t = (_controller.value - i * 0.22) % 1.0;
            final up = Curves.easeOutCubic.transform(t.clamp(0.0, 1.0));
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Transform.scale(
                scale: 0.8 + 0.35 * up,
                child: Opacity(
                  opacity: (0.35 + 0.6 * up).clamp(0.0, 1.0),
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: _cClay,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

/// Bottom sheet holding the two AI privacy toggles -- the same settings
/// stored in the profile's privacySettings (canonical edit home is
/// Settings > Data & Privacy). Surfaced in the AI chat header because
/// that's where their effect is instantly visible: with memory off, the
/// next message sends no history; with diary access off, journal text is
/// excluded from the assistant's context.
class _PrivacySheet extends StatefulWidget {
  const _PrivacySheet({
    required this.initialProfile,
    required this.service,
    required this.onProfileUpdated,
  });

  final HealthProfile initialProfile;
  final HealthProfileService service;
  final ValueChanged<HealthProfile> onProfileUpdated;

  @override
  State<_PrivacySheet> createState() => _PrivacySheetState();
}

class _PrivacySheetState extends State<_PrivacySheet> {
  late HealthProfile _profile;

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile;
  }

  Future<void> _toggle({required String field, required bool value}) async {
    final updated = await widget.service.updateProfile(
      (p) => p.copyWith(
        privacySettings: p.privacySettings.copyWith(
          aiCanAccessDiary: field == 'diary' ? value : null,
          aiMemoryEnabled: field == 'memory' ? value : null,
        ),
      ),
    );
    if (!mounted) return;
    setState(() => _profile = updated);
    widget.onProfileUpdated(updated);
  }

  @override
  Widget build(BuildContext context) {
    final settings = _profile.privacySettings;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'AI privacy',
              style: AppTextStyles.sans(size: 16, weight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Choose what Saheli AI is allowed to do during check-ins.',
              style: AppTextStyles.sans(
                size: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('📖', style: TextStyle(fontSize: 16)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI can read my diary',
                        style: AppTextStyles.sans(
                          size: 13,
                          weight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Off: Saheli won\'t reference your journal entries '
                        'in replies.',
                        style: AppTextStyles.sans(
                          size: 11,
                          color: AppColors.textSecondary,
                        ).copyWith(height: 1.3),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                BouncySwitch(
                  value: settings.aiCanAccessDiary,
                  onChanged: (v) => _toggle(field: 'diary', value: v),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('🧠', style: TextStyle(fontSize: 16)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI remembers past conversations',
                        style: AppTextStyles.sans(
                          size: 13,
                          weight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Off: every message is sent with no chat history, '
                        'even within this session.',
                        style: AppTextStyles.sans(
                          size: 11,
                          color: AppColors.textSecondary,
                        ).copyWith(height: 1.3),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                BouncySwitch(
                  value: settings.aiMemoryEnabled,
                  onChanged: (v) => _toggle(field: 'memory', value: v),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'These same controls also live in Settings > Data & Privacy, '
              'along with "Clear AI memory" and "Delete diary entries".',
              style: AppTextStyles.sans(
                size: 11,
                color: AppColors.textSecondary,
              ).copyWith(height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}
