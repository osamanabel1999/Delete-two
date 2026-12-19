// Automatic FlutterFlow imports
import '/flutter_flow/ff_builtin_enums.dart';
import '/actions/actions.dart' as action_blocks;
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/custom_code/actions/index.dart'; // Imports custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'package:http/http.dart' as http;
import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';

// --- Approved EFB Night Palette (Matched to WeatherTrainerRemoteWidget) ---
const Color efbBg = Color(0xFF0B111A);
const Color efbCard = Color(0xFF101923);
const Color efbBorder = Color(0xFF26364D);
const Color efbTextMuted = Color(0xFF8B949E);
const Color efbAccent = Color(0xFF639DF0);
const Color efbButtonDark = Color(0xFF15335E);
const Color efbWhite = Color(0xFFFFFFFF);
const Color efbFieldBg = Color(0xFF0B1521);
const Color efbHeading = Color(0xFF9BB8E1);
const Color efbSmallValue = Color(0xFF8FA9CE);
const Color efbDirectionInactive = Color(0xF20A1420);

const Color cDanger = Color(0xFFFF5252);
const Color cWarn = Color(0xFFFFD740);
const Color cGood = Color(0xFF69F0AE);
const Color cWeather = Color(0xFF9BB8E1);
const Color cRoger = Color(0xFF9BB8E1);
const Color cDestructiveBg = Color(0xFF381C24);

// Muted, matte avionics tones for CPDLC urgent response keys
const Color _cWilcoBg = Color(0xFF10241D);
const Color _cWilcoBorder = Color(0xFF2E6B50);
const Color _cStandbyBg = Color(0xFF261F10);
const Color _cStandbyBorder = Color(0xFF7A6326);
const Color _cUnableBg = Color(0xFF381C24);
const Color _cUnableBorder = Color(0xFF8F343C);
const Color _cRogerBg = Color(0xFF13243B);
const Color _cRogerBorder = Color(0xFF3C5C84);

// ==========================================
// STATIC SESSION MEMORY (يحفظ البيانات أثناء التنقل داخل التطبيق)
// ==========================================
class _AcarsSession {
  // FIX: The original declaration was `List>`, which is invalid Dart syntax.
  static List<Map<String, dynamic>> mailbox = <Map<String, dynamic>>[];
  static bool isOnline = false;
  static bool isVatsim = true;
  static bool telexIsAtc = false;
  static String logonCode = "";
  static String callsign = "";
  static String telexTo = "";
  static String telexMsg = "";
  static String cpdlcStation = "";
  static String icao = "";
  static String ocWpt = "";
  static String ocTime = "";
  static String ocFl = "";
  static String ocSpd = "";
  static String ocNext = "";
  static String ocEto = "";
  static String ocFuel = "";
  static String ocTemp = "";
  static String quickReqInput = "";
}

class AcarsEfbWidget extends StatefulWidget {
  const AcarsEfbWidget({
    Key? key,
    this.width,
    this.height,
  }) : super(key: key);

  final double? width;
  final double? height;

  @override
  _AcarsEfbWidgetState createState() => _AcarsEfbWidgetState();
}

class _AcarsEfbWidgetState extends State<AcarsEfbWidget>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  // --- Controllers ---
  final TextEditingController _logonCodeCtrl = TextEditingController();
  final TextEditingController _callsignCtrl = TextEditingController();
  final TextEditingController _telexToCtrl = TextEditingController();
  final TextEditingController _telexMsgCtrl = TextEditingController();
  final TextEditingController _cpdlcStationCtrl = TextEditingController();
  final TextEditingController _icaoCtrl = TextEditingController();
  final TextEditingController _ocWpt = TextEditingController();
  final TextEditingController _ocTime = TextEditingController();
  final TextEditingController _ocFl = TextEditingController();
  final TextEditingController _ocSpd = TextEditingController();
  final TextEditingController _ocNext = TextEditingController();
  final TextEditingController _ocEto = TextEditingController();
  final TextEditingController _ocFuel = TextEditingController();
  final TextEditingController _ocTemp = TextEditingController();
  final TextEditingController _quickReqInputCtrl = TextEditingController();

  // Validation States
  bool _logonError = false;
  bool _callsignError = false;
  bool _posRepAttempted = false;

  // Local State References
  bool _telexIsAtc = false;
  bool _isVatsim = true;
  bool _isOnline = false;
  String? _activeQuickReq;
  // FIX: The original declaration was `List>`, which is invalid Dart syntax.
  List<Map<String, dynamic>> _mailbox = <Map<String, dynamic>>[];
  int _mobileTabIndex = 0;

  Timer? _pollingTimer;
  final AudioPlayer _audioPlayer = AudioPlayer();
  final String _hoppieUrl = 'http://www.hoppie.nl/acars/system/connect.html';

  @override
  void initState() {
    super.initState();

    // Restore live session data (to prevent clearing when changing pages).
    _mailbox = _AcarsSession.mailbox;
    _isOnline = _AcarsSession.isOnline;
    _isVatsim = _AcarsSession.isVatsim;
    _telexIsAtc = _AcarsSession.telexIsAtc;

    _logonCodeCtrl.text = _AcarsSession.logonCode;
    _callsignCtrl.text = _AcarsSession.callsign;
    _telexToCtrl.text = _AcarsSession.telexTo;
    _telexMsgCtrl.text = _AcarsSession.telexMsg;
    _cpdlcStationCtrl.text = _AcarsSession.cpdlcStation;
    _icaoCtrl.text = _AcarsSession.icao;
    _ocWpt.text = _AcarsSession.ocWpt;
    _ocTime.text = _AcarsSession.ocTime;
    _ocFl.text = _AcarsSession.ocFl;
    _ocSpd.text = _AcarsSession.ocSpd;
    _ocNext.text = _AcarsSession.ocNext;
    _ocEto.text = _AcarsSession.ocEto;
    _ocFuel.text = _AcarsSession.ocFuel;
    _ocTemp.text = _AcarsSession.ocTemp;
    _quickReqInputCtrl.text = _AcarsSession.quickReqInput;

    _loadLogonData();

    // Listeners to update memory automatically.
    _logonCodeCtrl.addListener(() {
      _AcarsSession.logonCode = _logonCodeCtrl.text;
      _saveLogonData();
      if (_logonCodeCtrl.text.isNotEmpty && _logonError && mounted) {
        setState(() => _logonError = false);
      }
    });

    _callsignCtrl.addListener(() {
      _AcarsSession.callsign = _callsignCtrl.text;
      _saveLogonData();
      if (_callsignCtrl.text.isNotEmpty && _callsignError && mounted) {
        setState(() => _callsignError = false);
      }
    });

    _telexToCtrl.addListener(() => _AcarsSession.telexTo = _telexToCtrl.text);
    _telexMsgCtrl
        .addListener(() => _AcarsSession.telexMsg = _telexMsgCtrl.text);
    _cpdlcStationCtrl
        .addListener(() => _AcarsSession.cpdlcStation = _cpdlcStationCtrl.text);
    _icaoCtrl.addListener(() => _AcarsSession.icao = _icaoCtrl.text);
    _ocWpt.addListener(() => _AcarsSession.ocWpt = _ocWpt.text);
    _ocTime.addListener(() => _AcarsSession.ocTime = _ocTime.text);
    _ocFl.addListener(() => _AcarsSession.ocFl = _ocFl.text);
    _ocSpd.addListener(() => _AcarsSession.ocSpd = _ocSpd.text);
    _ocNext.addListener(() => _AcarsSession.ocNext = _ocNext.text);
    _ocEto.addListener(() => _AcarsSession.ocEto = _ocEto.text);
    _ocFuel.addListener(() => _AcarsSession.ocFuel = _ocFuel.text);
    _ocTemp.addListener(() => _AcarsSession.ocTemp = _ocTemp.text);
    _quickReqInputCtrl.addListener(
        () => _AcarsSession.quickReqInput = _quickReqInputCtrl.text);

    _pollingTimer = Timer.periodic(const Duration(seconds: 60), (timer) {
      if (mounted && _isOnline) {
        _checkInbox('poll');
      }
    });
  }

  Future<void> _saveLogonData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('saved_logon_code', _logonCodeCtrl.text);
      await prefs.setString('saved_callsign', _callsignCtrl.text);
    } catch (_) {
      // Keep the widget usable even if local preference storage is unavailable.
    }
  }

  Future<void> _loadLogonData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;

      final String? savedCode = prefs.getString('saved_logon_code');
      final String? savedCallsign = prefs.getString('saved_callsign');

      if (savedCode != null && savedCode.isNotEmpty) {
        _logonCodeCtrl.text = savedCode;
      }
      if (savedCallsign != null && savedCallsign.isNotEmpty) {
        _callsignCtrl.text = savedCallsign;
      }
    } catch (_) {
      // Missing preferences should not prevent the custom widget from loading.
    }
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _audioPlayer.dispose();

    // Dispose every controller owned by this State to avoid memory leaks.
    _logonCodeCtrl.dispose();
    _callsignCtrl.dispose();
    _telexToCtrl.dispose();
    _telexMsgCtrl.dispose();
    _cpdlcStationCtrl.dispose();
    _icaoCtrl.dispose();
    _ocWpt.dispose();
    _ocTime.dispose();
    _ocFl.dispose();
    _ocSpd.dispose();
    _ocNext.dispose();
    _ocEto.dispose();
    _ocFuel.dispose();
    _ocTemp.dispose();
    _quickReqInputCtrl.dispose();

    super.dispose();
  }

  bool _validateLogon() {
    bool hasError = false;
    if (_logonCodeCtrl.text.trim().isEmpty) {
      _logonError = true;
      hasError = true;
    }
    if (_callsignCtrl.text.trim().isEmpty) {
      _callsignError = true;
      hasError = true;
    }

    if (hasError) {
      setState(() {});
      _showError("CALLSIGN AND LOGON CODE ARE REQUIRED!");
      return false;
    }
    return true;
  }

  Future<void> _sendMessage(String to, String type, String packet,
      {bool showInMailbox = true}) async {
    if (!_validateLogon()) return;

    String target = to.trim().toUpperCase();
    if (!_isVatsim &&
        !target.startsWith('IVAO-') &&
        target != 'SERVER' &&
        target != 'METAR' &&
        target != 'TAF') {
      target = 'IVAO-$target';
    }

    try {
      final response = await http.post(
        Uri.parse(_hoppieUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'logon': _logonCodeCtrl.text.trim(),
          'from': _callsignCtrl.text.trim().toUpperCase(),
          'to': target,
          'type': type,
          'packet': packet,
        },
      );

      if (!mounted) return;
      final String body = response.body.trim();
      if (response.statusCode == 200 && body.startsWith('ok')) {
        setState(() {
          _isOnline = true;
          _AcarsSession.isOnline = true;
        });

        if (showInMailbox && type != 'ping') {
          _addToMailbox("OUT", "To $target: $packet");
        }

        if (body.length > 3 && body.contains('{') && body.contains('}')) {
          final String content =
              body.substring(body.indexOf('{') + 1, body.lastIndexOf('}'));
          _addToMailbox("IN", content);
        }
      } else {
        _showError("Failed to send message. Server rejected.");
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isOnline = false;
        _AcarsSession.isOnline = false;
      });
      _showError("Connection Error. Check your internet.");
    }
  }

  Future<void> _checkInbox(String pollType) async {
    if (_logonCodeCtrl.text.trim().isEmpty ||
        _callsignCtrl.text.trim().isEmpty) {
      return;
    }

    try {
      final response = await http.post(
        Uri.parse(_hoppieUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'logon': _logonCodeCtrl.text.trim(),
          'from': _callsignCtrl.text.trim().toUpperCase(),
          'to': 'SERVER',
          'type': pollType,
          'packet': '',
        },
      );

      if (!mounted) return;
      final String body = response.body.trim();
      if (response.statusCode == 200 && body.startsWith('ok')) {
        setState(() {
          _isOnline = true;
          _AcarsSession.isOnline = true;
        });

        if (body.length > 3 && body.contains('{') && body.contains('}')) {
          final String content =
              body.substring(body.indexOf('{') + 1, body.lastIndexOf('}'));
          _addToMailbox("IN", content);

          if (pollType == 'poll') {
            _playChime();
            _showFloatingNotification();
          }
        }
      }
    } catch (_) {
      // Inbox polling is intentionally silent when the network is unavailable.
    }
  }

  void _addToMailbox(String direction, String message) {
    final DateTime nowUtc = DateTime.now().toUtc();
    final String time =
        "${nowUtc.hour.toString().padLeft(2, '0')}${nowUtc.minute.toString().padLeft(2, '0')}Z";

    setState(() {
      _mailbox.insert(0, {
        "time": time,
        "dir": direction,
        "msg": message,
      });
    });
  }

  void _playChime() async {
    try {
      await _audioPlayer.play(AssetSource('audio/atc_msg.mp3'));
    } catch (_) {
      // Missing audio asset must not interrupt ACARS operation.
    }
  }

  void _showFloatingNotification() {
    final OverlayState? overlayState = Overlay.maybeOf(context);
    if (overlayState == null || !mounted) return;

    final OverlayEntry overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        top: 60.0,
        left: MediaQuery.of(context).size.width * 0.1,
        width: MediaQuery.of(context).size.width * 0.8,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
            decoration: BoxDecoration(
              color: efbCard.withOpacity(0.96),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: efbAccent, width: 1.0),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                    color: Color(0x4D000000),
                    blurRadius: 15,
                    offset: Offset(0, 5)),
                BoxShadow(
                    color: Color(0x1F639DF0), blurRadius: 12, spreadRadius: 1),
              ],
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.mark_email_unread, color: efbAccent, size: 22),
                SizedBox(width: 10),
                Text(
                  "NEW ATC MESSAGE",
                  style: TextStyle(
                    color: efbWhite,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    overlayState.insert(overlayEntry);
    Future.delayed(const Duration(seconds: 4), () {
      if (overlayEntry.mounted) {
        overlayEntry.remove();
      }
    });
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: cDanger, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                msg,
                style: const TextStyle(
                  color: efbWhite,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: cDestructiveBg,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: cDanger, width: 1.0),
        ),
      ),
    );
  }

  // Unified card decoration matching WeatherTrainerRemoteWidget.
  BoxDecoration _panelDecoration() {
    return BoxDecoration(
      color: efbCard,
      borderRadius: BorderRadius.circular(9),
      border: Border.all(color: efbBorder, width: 1),
      boxShadow: const <BoxShadow>[
        BoxShadow(
            color: Color(0x16000000), blurRadius: 15, offset: Offset(0, 5)),
      ],
    );
  }

  // ==========================================
  // MAIN BUILDER (بدون SafeArea كما طلبت)
  // ==========================================
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Container(
      width: widget.width,
      height: widget.height,
      color: efbBg,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 800) {
              return _buildMobileLayout();
            } else {
              return _buildTabletLayout();
            }
          },
        ),
      ),
    );
  }

  // ==========================================
  // TABLET / IPAD LAYOUT (معدل لمنع التداخل)
  // ==========================================
  Widget _buildTabletLayout() {
    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        children: [
          _buildHeader(),
          const SizedBox(height: 12),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Column 1: mailbox expands freely.
                Expanded(flex: 3, child: _buildMailboxAndTelex()),
                const SizedBox(width: 12),
                // Column 2: scrollable to prevent vertical overflow.
                Expanded(
                  flex: 3,
                  child: SingleChildScrollView(
                    child: _buildQuickRequestsAndWeather(),
                  ),
                ),
                const SizedBox(width: 12),
                // Column 3: scrollable to prevent vertical overflow.
                Expanded(
                  flex: 3,
                  child: SingleChildScrollView(
                    child: _buildCpdlcAndOceanic(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // MOBILE SMART LAYOUT
  // ==========================================
  Widget _buildMobileLayout() {
    return Column(
      children: [
        _buildMobileHeader(),
        _buildMobileTabBar(),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: SingleChildScrollView(
              child: _getMobileTabContent(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileHeader() {
    return Container(
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      padding: const EdgeInsets.all(10),
      decoration: _panelDecoration(),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: efbFieldBg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: (_isOnline ? cGood : cDanger).withOpacity(0.45),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle,
                        color: _isOnline ? cGood : cDanger, size: 8),
                    const SizedBox(width: 6),
                    Text(
                      _isOnline ? "ONLINE" : "OFFLINE",
                      style: TextStyle(
                        color: _isOnline ? cGood : cDanger,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: efbButtonDark,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: efbAccent.withOpacity(0.45),
                        width: 1,
                      ),
                    ),
                    child: const Icon(Icons.flight, color: efbAccent, size: 13),
                  ),
                  const SizedBox(width: 7),
                  const Text(
                    "DATALINK",
                    style: TextStyle(
                      color: efbWhite,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: _buildModernInput(
                  _callsignCtrl,
                  "Callsign",
                  isError: _callsignError,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: _buildModernInput(
                  _logonCodeCtrl,
                  "Logon Code",
                  obscure: true,
                  isError: _logonError,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                decoration: BoxDecoration(
                  color: efbFieldBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: ToggleButtons(
                  isSelected: [_isVatsim, !_isVatsim],
                  onPressed: (index) {
                    setState(() {
                      _isVatsim = index == 0;
                      _AcarsSession.isVatsim = _isVatsim;
                    });
                  },
                  color: efbTextMuted,
                  selectedColor: efbWhite,
                  fillColor: efbButtonDark,
                  borderColor: efbBorder,
                  selectedBorderColor: efbAccent,
                  borderWidth: 1,
                  borderRadius: BorderRadius.circular(6),
                  constraints:
                      const BoxConstraints(minHeight: 36, minWidth: 45),
                  children: const [
                    Text("VAT",
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 10)),
                    Text("IVA",
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 10)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMobileTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      padding: const EdgeInsets.all(3),
      height: 40,
      decoration: _panelDecoration(),
      child: Row(
        children: [
          _buildMobileTabBtn(0, "📡 COMM"),
          const SizedBox(width: 4),
          _buildMobileTabBtn(1, "✈️ ATC/WX"),
          const SizedBox(width: 4),
          _buildMobileTabBtn(2, "🌍 OCEANIC"),
        ],
      ),
    );
  }

  Widget _buildMobileTabBtn(int index, String title) {
    final bool isActive = _mobileTabIndex == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _mobileTabIndex = index),
        borderRadius: BorderRadius.circular(6),
        child: Container(
          decoration: BoxDecoration(
            color: isActive ? efbButtonDark : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: isActive ? efbAccent : Colors.transparent,
              width: 1,
            ),
            boxShadow: isActive
                ? const <BoxShadow>[
                    BoxShadow(
                        color: Color(0x1F639DF0),
                        blurRadius: 10,
                        spreadRadius: 0.5),
                  ]
                : const <BoxShadow>[],
          ),
          alignment: Alignment.center,
          child: Text(
            title,
            style: TextStyle(
              color: isActive ? efbWhite : efbTextMuted,
              fontWeight: isActive ? FontWeight.w800 : FontWeight.w700,
              fontSize: 11,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ),
    );
  }

  Widget _getMobileTabContent() {
    switch (_mobileTabIndex) {
      case 0:
        return _buildMobileMailboxTab();
      case 1:
        return _buildMobileQuickAtcTab();
      case 2:
        return _buildMobileCpdlcTab();
      default:
        return Container();
    }
  }

  Widget _buildMobileMailboxTab() {
    return Column(
      children: [
        SizedBox(
          height: 300,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: _panelDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(Icons.mail_outline, color: efbAccent, size: 16),
                    SizedBox(width: 8),
                    Text(
                      "MAILBOX",
                      style: TextStyle(
                        color: efbHeading,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Divider(color: efbBorder, thickness: 1.0),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.builder(
                    itemCount: _mailbox.length,
                    itemBuilder: (context, index) {
                      final msg = _mailbox[index];
                      final bool isIn = msg['dir'] == "IN";
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8.0),
                        padding: const EdgeInsets.all(10.0),
                        decoration: BoxDecoration(
                          color: efbFieldBg,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: efbBorder),
                        ),
                        child: RichText(
                          text: TextSpan(
                            style: const TextStyle(
                                fontFamily: 'Courier', fontSize: 12),
                            children: [
                              TextSpan(
                                text: "${msg['time']}   ",
                                style: const TextStyle(color: efbSmallValue),
                              ),
                              TextSpan(
                                text: isIn ? "ATC   " : "OUT   ",
                                style: TextStyle(
                                  color: isIn ? cWeather : efbAccent,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              TextSpan(
                                text: msg['msg']?.toString() ?? '',
                                style: const TextStyle(color: efbWhite),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildActionBtn(
                        "PEEK",
                        () => _checkInbox('peek'),
                        efbDirectionInactive,
                        borderColor: efbBorder,
                        icon: Icons.visibility_outlined,
                        textColor: efbWhite,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildActionBtn(
                        "POLL",
                        () => _checkInbox('poll'),
                        efbDirectionInactive,
                        borderColor: efbBorder,
                        icon: Icons.refresh,
                        textColor: efbWhite,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildActionBtn(
                        "CLEAR",
                        () {
                          setState(() {
                            _mailbox.clear();
                            _AcarsSession.mailbox.clear();
                          });
                        },
                        cDestructiveBg,
                        borderColor: cDanger,
                        icon: Icons.delete_outline,
                        textColor: cDanger,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: _panelDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  Icon(Icons.chat_outlined, color: efbAccent, size: 16),
                  SizedBox(width: 8),
                  Text(
                    "TELEX (FREE TEXT)",
                    style: TextStyle(
                      color: efbHeading,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: efbFieldBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: ToggleButtons(
                      isSelected: [_telexIsAtc, !_telexIsAtc],
                      onPressed: (index) {
                        setState(() {
                          _telexIsAtc = index == 0;
                          _AcarsSession.telexIsAtc = _telexIsAtc;
                        });
                      },
                      color: efbTextMuted,
                      selectedColor: efbWhite,
                      fillColor: efbButtonDark,
                      borderColor: efbBorder,
                      selectedBorderColor: efbAccent,
                      borderWidth: 1,
                      borderRadius: BorderRadius.circular(6),
                      constraints:
                          const BoxConstraints(minHeight: 36, minWidth: 50),
                      children: const [
                        Text("ATC",
                            style: TextStyle(
                                fontSize: 10.5, fontWeight: FontWeight.w800)),
                        Text("AIRLINE",
                            style: TextStyle(
                                fontSize: 10.5, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildModernInput(
                      _telexToCtrl,
                      _telexIsAtc ? "ATC Station" : "Callsign",
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _telexMsgCtrl,
                style: const TextStyle(color: efbWhite, fontSize: 13),
                decoration: InputDecoration(
                  hintText: "Enter free text message...",
                  hintStyle: TextStyle(
                      color: efbTextMuted.withOpacity(0.7), fontSize: 12),
                  filled: true,
                  fillColor: efbFieldBg,
                  enabledBorder: OutlineInputBorder(
                    borderSide: const BorderSide(color: efbBorder, width: 1.0),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: const BorderSide(color: efbAccent, width: 1.0),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  contentPadding: const EdgeInsets.all(12),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 10),
              _buildActionBtn(
                "SEND",
                () {
                  _sendMessage(
                    _telexIsAtc ? _cpdlcStationCtrl.text : _telexToCtrl.text,
                    'telex',
                    _telexMsgCtrl.text,
                  );
                  _telexMsgCtrl.clear();
                },
                efbButtonDark,
                borderColor: efbAccent,
                icon: Icons.send,
                textColor: efbWhite,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileQuickAtcTab() {
    return _buildQuickRequestsAndWeather();
  }

  Widget _buildMobileCpdlcTab() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: _panelDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  Icon(Icons.radar_outlined, color: efbAccent, size: 16),
                  SizedBox(width: 8),
                  Text(
                    "CPDLC STATION",
                    style: TextStyle(
                      color: efbHeading,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildModernInput(
                        _cpdlcStationCtrl, "Logon Station (e.g. HECC)"),
                  ),
                  const SizedBox(width: 10),
                  _buildActionBtn(
                    "LOGON",
                    () => _sendMessage(_cpdlcStationCtrl.text, 'ping', ''),
                    efbButtonDark,
                    borderColor: efbAccent,
                    textColor: efbWhite,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                "URGENT CPDLC RESPONSE",
                style: TextStyle(
                  color: efbHeading,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _buildCpdlcBtn(
                    "WILCO",
                    Icons.check_circle_outline,
                    cGood,
                    () =>
                        _sendMessage(_cpdlcStationCtrl.text, 'cpdlc', 'WILCO'),
                    bgColor: _cWilcoBg,
                    borderColor: _cWilcoBorder,
                  ),
                  const SizedBox(width: 10),
                  _buildCpdlcBtn(
                    "STANDBY",
                    Icons.access_time,
                    cWarn,
                    () => _sendMessage(
                        _cpdlcStationCtrl.text, 'cpdlc', 'STANDBY'),
                    bgColor: _cStandbyBg,
                    borderColor: _cStandbyBorder,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildCpdlcBtn(
                    "UNABLE",
                    Icons.cancel_outlined,
                    cDanger,
                    () =>
                        _sendMessage(_cpdlcStationCtrl.text, 'cpdlc', 'UNABLE'),
                    bgColor: _cUnableBg,
                    borderColor: _cUnableBorder,
                  ),
                  const SizedBox(width: 10),
                  _buildCpdlcBtn(
                    "ROGER",
                    Icons.chat_bubble_outline,
                    cRoger,
                    () =>
                        _sendMessage(_cpdlcStationCtrl.text, 'cpdlc', 'ROGER'),
                    bgColor: _cRogerBg,
                    borderColor: _cRogerBorder,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: _panelDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  Icon(Icons.language, color: efbAccent, size: 16),
                  SizedBox(width: 8),
                  Text(
                    "OCEANIC POS REP",
                    style: TextStyle(
                      color: efbHeading,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                childAspectRatio: 1.8,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                children: [
                  _buildLabeledInput("WPT", _ocWpt, "e.g. NAT A",
                      isError: _posRepAttempted && _ocWpt.text.isEmpty),
                  _buildLabeledInput("TIME", _ocTime, "HHMMZ",
                      isError: _posRepAttempted && _ocTime.text.isEmpty),
                  _buildLabeledInput("FL", _ocFl, "e.g. 350",
                      isError: _posRepAttempted && _ocFl.text.isEmpty),
                  _buildLabeledInput("SPD", _ocSpd, "e.g. 480",
                      isError: _posRepAttempted && _ocSpd.text.isEmpty),
                  _buildLabeledInput("NEXT", _ocNext, "e.g. RNP",
                      isError: _posRepAttempted && _ocNext.text.isEmpty),
                  _buildLabeledInput("ETO", _ocEto, "HHMMZ",
                      isError: _posRepAttempted && _ocEto.text.isEmpty),
                  _buildLabeledInput("FUEL", _ocFuel, "e.g. 12.5",
                      isError: _posRepAttempted && _ocFuel.text.isEmpty),
                  _buildLabeledInput("TEMP", _ocTemp, "e.g. -50",
                      isError: _posRepAttempted && _ocTemp.text.isEmpty),
                ],
              ),
              const SizedBox(height: 12),
              _buildActionBtn(
                "SEND POS REP",
                () {
                  setState(() => _posRepAttempted = true);
                  if (!_validateLogon()) return;
                  if (_ocWpt.text.isEmpty ||
                      _ocTime.text.isEmpty ||
                      _ocFl.text.isEmpty ||
                      _ocSpd.text.isEmpty ||
                      _ocNext.text.isEmpty ||
                      _ocEto.text.isEmpty ||
                      _ocFuel.text.isEmpty ||
                      _ocTemp.text.isEmpty) {
                    _showError(
                        "⚠️ All fields are required for Position Report.");
                    return;
                  }
                  final String report =
                      "POS REP: ${_ocWpt.text} AT ${_ocTime.text}, FL${_ocFl.text}, M${_ocSpd.text}. EST ${_ocNext.text} AT ${_ocEto.text}. FUEL ${_ocFuel.text}, TEMP ${_ocTemp.text}";
                  _sendMessage(_cpdlcStationCtrl.text, 'telex', report);
                  setState(() => _posRepAttempted = false);
                },
                efbButtonDark,
                borderColor: efbAccent,
                icon: Icons.send,
                textColor: efbWhite,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================
  // SHARED WIDGETS
  // ==========================================

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: _panelDecoration(),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: efbFieldBg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: (_isOnline ? cGood : cDanger).withOpacity(0.45),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.circle, color: _isOnline ? cGood : cDanger, size: 9),
                const SizedBox(width: 6),
                Text(
                  _isOnline ? "ONLINE" : "OFFLINE",
                  style: TextStyle(
                    color: _isOnline ? cGood : cDanger,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: efbButtonDark,
                  borderRadius: BorderRadius.circular(7),
                  border:
                      Border.all(color: efbAccent.withOpacity(0.45), width: 1),
                ),
                child: const Icon(Icons.flight, color: efbAccent, size: 17),
              ),
              const SizedBox(width: 8),
              const Text(
                "ACARS / CPDLC DATALINK",
                style: TextStyle(
                  color: efbWhite,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
          Row(
            children: [
              _buildModernInput(
                _callsignCtrl,
                "Callsign (e.g. MSR123)",
                width: 140,
                isError: _callsignError,
              ),
              const SizedBox(width: 10),
              _buildModernInput(
                _logonCodeCtrl,
                "Logon Code",
                obscure: true,
                width: 110,
                isError: _logonError,
              ),
              const SizedBox(width: 10),
              Container(
                decoration: BoxDecoration(
                    color: efbFieldBg, borderRadius: BorderRadius.circular(6)),
                child: ToggleButtons(
                  isSelected: [_isVatsim, !_isVatsim],
                  onPressed: (index) {
                    setState(() {
                      _isVatsim = index == 0;
                      _AcarsSession.isVatsim = _isVatsim;
                    });
                  },
                  color: efbTextMuted,
                  selectedColor: efbWhite,
                  fillColor: efbButtonDark,
                  borderColor: efbBorder,
                  selectedBorderColor: efbAccent,
                  borderWidth: 1,
                  borderRadius: BorderRadius.circular(6),
                  constraints:
                      const BoxConstraints(minHeight: 36, minWidth: 58),
                  children: const [
                    Text("VATSIM",
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 10.5)),
                    Text("IVAO",
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 10.5)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMailboxAndTelex() {
    return Column(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: _panelDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(Icons.mail_outline, color: efbAccent, size: 16),
                    SizedBox(width: 8),
                    Text(
                      "MAILBOX",
                      style: TextStyle(
                        color: efbHeading,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Divider(color: efbBorder, thickness: 1.0),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.builder(
                    itemCount: _mailbox.length,
                    itemBuilder: (context, index) {
                      final msg = _mailbox[index];
                      final bool isIn = msg['dir'] == "IN";
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8.0),
                        padding: const EdgeInsets.all(10.0),
                        decoration: BoxDecoration(
                          color: efbFieldBg,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: efbBorder),
                        ),
                        child: RichText(
                          text: TextSpan(
                            style: const TextStyle(
                                fontFamily: 'Courier', fontSize: 12),
                            children: [
                              TextSpan(
                                  text: "${msg['time']}   ",
                                  style: const TextStyle(color: efbSmallValue)),
                              TextSpan(
                                  text: isIn ? "ATC   " : "OUT   ",
                                  style: TextStyle(
                                      color: isIn ? cWeather : efbAccent,
                                      fontWeight: FontWeight.bold)),
                              TextSpan(
                                  text: msg['msg']?.toString() ?? '',
                                  style: const TextStyle(color: efbWhite)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(
                      child: _buildActionBtn(
                        "PEEK",
                        () => _checkInbox('peek'),
                        efbDirectionInactive,
                        borderColor: efbBorder,
                        icon: Icons.visibility_outlined,
                        textColor: efbWhite,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildActionBtn(
                        "POLL",
                        () => _checkInbox('poll'),
                        efbDirectionInactive,
                        borderColor: efbBorder,
                        icon: Icons.refresh,
                        textColor: efbWhite,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildActionBtn(
                        "CLEAR",
                        () {
                          setState(() {
                            _mailbox.clear();
                            _AcarsSession.mailbox.clear();
                          });
                        },
                        cDestructiveBg,
                        borderColor: cDanger,
                        icon: Icons.delete_outline,
                        textColor: cDanger,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: _panelDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  Icon(Icons.chat_outlined, color: efbAccent, size: 16),
                  SizedBox(width: 8),
                  Text(
                    "TELEX (FREE TEXT)",
                    style: TextStyle(
                      color: efbHeading,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // TO selector retained for the iPad layout.
              Row(
                children: [
                  const Text(
                    "TO:  ",
                    style: TextStyle(
                      color: efbHeading,
                      fontWeight: FontWeight.w800,
                      fontSize: 10,
                      letterSpacing: 0.7,
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                        color: efbFieldBg,
                        borderRadius: BorderRadius.circular(6)),
                    child: ToggleButtons(
                      isSelected: [_telexIsAtc, !_telexIsAtc],
                      onPressed: (index) {
                        setState(() {
                          _telexIsAtc = index == 0;
                          _AcarsSession.telexIsAtc = _telexIsAtc;
                        });
                      },
                      color: efbTextMuted,
                      selectedColor: efbWhite,
                      fillColor: efbButtonDark,
                      borderColor: efbBorder,
                      selectedBorderColor: efbAccent,
                      borderWidth: 1,
                      borderRadius: BorderRadius.circular(6),
                      constraints:
                          const BoxConstraints(minHeight: 36, minWidth: 58),
                      children: const [
                        Text("ATC",
                            style: TextStyle(
                                fontSize: 10.5, fontWeight: FontWeight.w800)),
                        Text("AIRLINE",
                            style: TextStyle(
                                fontSize: 10.5, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildModernInput(
                      _telexToCtrl,
                      _telexIsAtc ? "ATC Station" : "Callsign",
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _telexMsgCtrl,
                style: const TextStyle(color: efbWhite, fontSize: 13),
                decoration: InputDecoration(
                  hintText: "Enter free text message...",
                  hintStyle: TextStyle(
                      color: efbTextMuted.withOpacity(0.7), fontSize: 12),
                  filled: true,
                  fillColor: efbFieldBg,
                  enabledBorder: OutlineInputBorder(
                    borderSide: const BorderSide(color: efbBorder, width: 1.0),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: const BorderSide(color: efbAccent, width: 1.0),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  contentPadding: const EdgeInsets.all(12),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 10),
              _buildActionBtn(
                "SEND",
                () {
                  _sendMessage(
                    _telexIsAtc ? _cpdlcStationCtrl.text : _telexToCtrl.text,
                    'telex',
                    _telexMsgCtrl.text,
                  );
                  _telexMsgCtrl.clear();
                },
                efbButtonDark,
                borderColor: efbAccent,
                icon: Icons.send,
                textColor: efbWhite,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAtcPadBtn(String id, String label, IconData icon) {
    final bool isActive = _activeQuickReq == id;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            if (isActive) {
              _activeQuickReq = null;
            } else {
              _activeQuickReq = id;
              _quickReqInputCtrl.clear();
            }
          });
        },
        borderRadius: BorderRadius.circular(6),
        child: Container(
          height: 85,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isActive ? efbButtonDark : efbDirectionInactive,
            borderRadius: BorderRadius.circular(6),
            border:
                Border.all(color: isActive ? efbAccent : efbBorder, width: 1.0),
            boxShadow: isActive
                ? const <BoxShadow>[
                    BoxShadow(
                        color: Color(0x1F639DF0),
                        blurRadius: 12,
                        spreadRadius: 1),
                  ]
                : const <BoxShadow>[],
          ),
          child: Stack(
            children: [
              Align(
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon,
                        color: isActive ? efbWhite : efbHeading, size: 26),
                    const SizedBox(height: 8),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: efbWhite,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: Icon(
                  Icons.chevron_right,
                  color: isActive ? efbAccent : efbTextMuted.withOpacity(0.5),
                  size: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _sendQuickReq() {
    if (!_validateLogon()) return;
    if (_quickReqInputCtrl.text.isEmpty) {
      _showError("⚠️ Please enter required data in the field.");
      return;
    }

    String msg = "";
    final String val = _quickReqInputCtrl.text.toUpperCase();
    switch (_activeQuickReq) {
      case 'PDC':
        msg = 'REQUEST PDC AT $val';
        break;
      case 'PUSH':
        msg = 'REQUEST PUSHBACK AND STARTUP FROM $val';
        break;
      case 'TAXI':
        msg = 'READY FOR TAXI FROM $val';
        break;
      case 'LVL':
        msg = 'REQUEST CLIMB/DESCENT TO $val';
        break;
      case 'DIR':
        msg = 'REQUEST DIRECT TO $val';
        break;
    }

    _sendMessage(_cpdlcStationCtrl.text, 'telex', msg);
    setState(() {
      _activeQuickReq = null;
      _quickReqInputCtrl.clear();
    });
  }

  String _getQuickReqHint() {
    switch (_activeQuickReq) {
      case 'PDC':
        return "ENTER STAND & ATIS (e.g. STAND 12, INFO C)";
      case 'PUSH':
        return "ENTER STAND / GATE (e.g. STAND 12)";
      case 'TAXI':
        return "ENTER CURRENT POSITION (e.g. STAND 12)";
      case 'LVL':
        return "ENTER REQUESTED FLIGHT LEVEL (e.g. FL350)";
      case 'DIR':
        return "ENTER TARGET WAYPOINT (e.g. PASOV)";
      default:
        return "";
    }
  }

  String _getQuickReqPlaceholder() {
    switch (_activeQuickReq) {
      case 'PDC':
        return "Stand & ATIS...";
      case 'PUSH':
        return "Gate / Stand...";
      case 'TAXI':
        return "Current Position...";
      case 'LVL':
        return "Flight Level...";
      case 'DIR':
        return "Waypoint...";
      default:
        return "";
    }
  }

  Widget _buildQuickRequestsAndWeather() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: _panelDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  Icon(Icons.headset_mic_outlined, color: efbAccent, size: 16),
                  SizedBox(width: 8),
                  Text(
                    "QUICK ATC REQUESTS",
                    style: TextStyle(
                      color: efbHeading,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildAtcPadBtn('PDC', 'PDC REQ', Icons.description_outlined),
                  const SizedBox(width: 10),
                  _buildAtcPadBtn('PUSH', 'REQ PUSH / START', Icons.flight),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildAtcPadBtn('TAXI', 'REQ TAXI', Icons.flight_takeoff),
                  const SizedBox(width: 10),
                  _buildAtcPadBtn('LVL', 'REQ LEVEL', Icons.swap_vert),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildAtcPadBtn('DIR', 'REQ DIRECT', Icons.route_outlined),
                ],
              ),
              if (_activeQuickReq != null) ...[
                const SizedBox(height: 16),
                const Divider(color: efbBorder, thickness: 1),
                const SizedBox(height: 8),
                Text(
                  _getQuickReqHint(),
                  style: const TextStyle(
                    color: efbAccent,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _buildModernInput(
                          _quickReqInputCtrl, _getQuickReqPlaceholder()),
                    ),
                    const SizedBox(width: 8),
                    _buildActionBtn(
                      "SEND",
                      _sendQuickReq,
                      efbButtonDark,
                      borderColor: efbAccent,
                      textColor: efbWhite,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: _panelDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  Icon(Icons.wb_cloudy_outlined, color: efbAccent, size: 16),
                  SizedBox(width: 8),
                  Text(
                    "WEATHER & ATIS",
                    style: TextStyle(
                      color: efbHeading,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildModernInput(_icaoCtrl, "ICAO (e.g. HECA)",
                  icon: Icons.search),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildWeatherBtn("METAR", Icons.cloud_outlined, () {
                    if (_icaoCtrl.text.trim().isEmpty) {
                      _showError("⚠️ Enter ICAO code first.");
                      return;
                    }
                    _sendMessage(
                        'SERVER', 'inforeq', 'METAR ${_icaoCtrl.text.trim()}');
                  }),
                  const SizedBox(width: 8),
                  _buildWeatherBtn("TAF", Icons.description_outlined, () {
                    if (_icaoCtrl.text.trim().isEmpty) {
                      _showError("⚠️ Enter ICAO code first.");
                      return;
                    }
                    _sendMessage(
                        'SERVER', 'inforeq', 'TAF ${_icaoCtrl.text.trim()}');
                  }),
                  const SizedBox(width: 8),
                  _buildWeatherBtn("D-ATIS", Icons.cell_tower, () {
                    if (_icaoCtrl.text.trim().isEmpty) {
                      _showError("⚠️ Enter ICAO code first.");
                      return;
                    }
                    // VATSIM/IVAO request format retained from the original code.
                    final String atisType = _isVatsim ? 'VATATIS' : 'ATIS';
                    _sendMessage('SERVER', 'inforeq',
                        '$atisType ${_icaoCtrl.text.trim()}');
                  }),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWeatherBtn(String label, IconData icon, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: efbDirectionInactive,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: efbBorder, width: 1.0),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: efbHeading, size: 21),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: efbWhite,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right,
                      color: efbTextMuted.withOpacity(0.65), size: 12),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCpdlcBtn(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap, {
    Color? bgColor,
    Color? borderColor,
  }) {
    final Color resolvedBg = bgColor ?? efbDirectionInactive;
    final Color resolvedBorder = borderColor ?? efbBorder;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        splashColor: color.withOpacity(0.14),
        highlightColor: color.withOpacity(0.08),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            color: resolvedBg,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: resolvedBorder, width: 1.0),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 8,
                  offset: Offset(0, 2)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(
                  color: efbWhite,
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCpdlcAndOceanic() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: _panelDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  Icon(Icons.radar_outlined, color: efbAccent, size: 16),
                  SizedBox(width: 8),
                  Text(
                    "CPDLC STATION",
                    style: TextStyle(
                      color: efbHeading,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildModernInput(
                        _cpdlcStationCtrl, "Logon Station (e.g. HECC)"),
                  ),
                  const SizedBox(width: 10),
                  _buildActionBtn(
                    "LOGON",
                    () => _sendMessage(_cpdlcStationCtrl.text, 'ping', ''),
                    efbButtonDark,
                    borderColor: efbAccent,
                    textColor: efbWhite,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                "URGENT CPDLC RESPONSE",
                style: TextStyle(
                  color: efbHeading,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _buildCpdlcBtn(
                    "WILCO",
                    Icons.check_circle_outline,
                    cGood,
                    () =>
                        _sendMessage(_cpdlcStationCtrl.text, 'cpdlc', 'WILCO'),
                    bgColor: _cWilcoBg,
                    borderColor: _cWilcoBorder,
                  ),
                  const SizedBox(width: 10),
                  _buildCpdlcBtn(
                    "STANDBY",
                    Icons.access_time,
                    cWarn,
                    () => _sendMessage(
                        _cpdlcStationCtrl.text, 'cpdlc', 'STANDBY'),
                    bgColor: _cStandbyBg,
                    borderColor: _cStandbyBorder,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildCpdlcBtn(
                    "UNABLE",
                    Icons.cancel_outlined,
                    cDanger,
                    () =>
                        _sendMessage(_cpdlcStationCtrl.text, 'cpdlc', 'UNABLE'),
                    bgColor: _cUnableBg,
                    borderColor: _cUnableBorder,
                  ),
                  const SizedBox(width: 10),
                  _buildCpdlcBtn(
                    "ROGER",
                    Icons.chat_bubble_outline,
                    cRoger,
                    () =>
                        _sendMessage(_cpdlcStationCtrl.text, 'cpdlc', 'ROGER'),
                    bgColor: _cRogerBg,
                    borderColor: _cRogerBorder,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: _panelDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  Icon(Icons.language, color: efbAccent, size: 16),
                  SizedBox(width: 8),
                  Text(
                    "OCEANIC POS REP",
                    style: TextStyle(
                      color: efbHeading,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                childAspectRatio: 1.8,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                children: [
                  _buildLabeledInput("WPT", _ocWpt, "e.g. NAT A",
                      isError: _posRepAttempted && _ocWpt.text.isEmpty),
                  _buildLabeledInput("TIME", _ocTime, "HHMMZ",
                      isError: _posRepAttempted && _ocTime.text.isEmpty),
                  _buildLabeledInput("FL", _ocFl, "e.g. 350",
                      isError: _posRepAttempted && _ocFl.text.isEmpty),
                  _buildLabeledInput("SPD", _ocSpd, "e.g. 480",
                      isError: _posRepAttempted && _ocSpd.text.isEmpty),
                  _buildLabeledInput("NEXT", _ocNext, "e.g. RNP",
                      isError: _posRepAttempted && _ocNext.text.isEmpty),
                  _buildLabeledInput("ETO", _ocEto, "HHMMZ",
                      isError: _posRepAttempted && _ocEto.text.isEmpty),
                  _buildLabeledInput("FUEL", _ocFuel, "e.g. 12.5",
                      isError: _posRepAttempted && _ocFuel.text.isEmpty),
                  _buildLabeledInput("TEMP", _ocTemp, "e.g. -50",
                      isError: _posRepAttempted && _ocTemp.text.isEmpty),
                ],
              ),
              const SizedBox(height: 12),
              _buildActionBtn(
                "SEND POS REP",
                () {
                  setState(() => _posRepAttempted = true);
                  if (!_validateLogon()) return;
                  if (_ocWpt.text.isEmpty ||
                      _ocTime.text.isEmpty ||
                      _ocFl.text.isEmpty ||
                      _ocSpd.text.isEmpty ||
                      _ocNext.text.isEmpty ||
                      _ocEto.text.isEmpty ||
                      _ocFuel.text.isEmpty ||
                      _ocTemp.text.isEmpty) {
                    _showError(
                        "⚠️ All fields are required for Position Report.");
                    return;
                  }
                  final String report =
                      "POS REP: ${_ocWpt.text} AT ${_ocTime.text}, FL${_ocFl.text}, M${_ocSpd.text}. EST ${_ocNext.text} AT ${_ocEto.text}. FUEL ${_ocFuel.text}, TEMP ${_ocTemp.text}";
                  _sendMessage(_cpdlcStationCtrl.text, 'telex', report);
                  setState(() => _posRepAttempted = false);
                },
                efbButtonDark,
                borderColor: efbAccent,
                icon: Icons.send,
                textColor: efbWhite,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLabeledInput(
      String label, TextEditingController ctrl, String hint,
      {bool isError = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: efbHeading,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
          ),
        ),
        const SizedBox(height: 4),
        Expanded(child: _buildModernInput(ctrl, hint, isError: isError)),
      ],
    );
  }

  Widget _buildModernInput(TextEditingController ctrl, String hint,
      {bool obscure = false,
      double? width,
      bool isError = false,
      IconData? icon}) {
    final Widget field = SizedBox(
      height: 38,
      child: TextField(
        controller: ctrl,
        obscureText: obscure,
        style: const TextStyle(color: efbWhite, fontSize: 13),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle:
              TextStyle(color: efbTextMuted.withOpacity(0.7), fontSize: 12),
          prefixIcon:
              icon != null ? Icon(icon, color: efbHeading, size: 16) : null,
          filled: true,
          fillColor: efbFieldBg,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(
                color: isError ? cDanger : efbBorder,
                width: isError ? 1.5 : 1.0),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(
                color: isError ? cDanger : efbAccent,
                width: isError ? 1.5 : 1.0),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
        ),
      ),
    );

    return width != null ? SizedBox(width: width, child: field) : field;
  }

  Widget _buildActionBtn(String label, VoidCallback onTap, Color bgColor,
      {Color? textColor, Color? borderColor, IconData? icon}) {
    final bool isSelectedAccent =
        bgColor == efbButtonDark && borderColor == efbAccent;
    return SizedBox(
      height: 38,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          boxShadow: isSelectedAccent
              ? const <BoxShadow>[
                  BoxShadow(
                      color: Color(0x1F639DF0),
                      blurRadius: 12,
                      spreadRadius: 1),
                ]
              : const <BoxShadow>[],
        ),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: bgColor,
            foregroundColor: textColor ?? efbWhite,
            padding: const EdgeInsets.symmetric(vertical: 0, horizontal: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
              side: BorderSide(color: borderColor ?? efbBorder, width: 1.0),
            ),
            elevation: 0,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          onPressed: onTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
