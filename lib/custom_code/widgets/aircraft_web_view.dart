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

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

class AircraftWebView extends StatefulWidget {
  const AircraftWebView({
    super.key,
    this.width,
    this.height,
    this.pcIp,
  });

  final double? width;
  final double? height;
  final String? pcIp;

  @override
  State<AircraftWebView> createState() => _AircraftWebViewState();
}

class _AircraftWebViewState extends State<AircraftWebView> {
  // Exact original palette only
  static const Color _kBg = Color(0xFF0B111A);
  static const Color _kSurface = Color(0xFF09111B);
  static const Color _kBorder = Color(0xFF223349);
  static const Color _kAccent = Color(0xFF639DF0);
  static const Color _kCyan = Color(0xFF38BDF8);
  static const Color _kMuted = Color(0xFF8EA4BE);

  // Remote GitHub Raw JSON URL
  static const String _kConfigUrl =
      'https://raw.githubusercontent.com/osamanabel1999/simulator-station-profiles/refs/heads/main/aircraft_profiles.json';

  // Local persistence keys
  static const String _kCacheKey = 'awv_profiles_json_v1';
  static const String _kActiveTabKey = 'awv_last_active_tab_v1';
  static const String _kSelPrefix = 'awv_selected_aircraft_v1_';

  static const List<String> _kTabIds = <String>['overhead', 'mcdu', 'efb'];
  static const List<String> _kTabLabels = <String>['OVERHEAD', 'MCDU', 'EFB'];
  static const List<IconData> _kTabIcons = <IconData>[
    Icons.tune_rounded,
    Icons.dialpad_rounded,
    Icons.tablet_mac_rounded,
  ];

  // Built-in default profile (Fenix A320)
  static const List<_AircraftProfile> _kDefaultProfiles = <_AircraftProfile>[
    _AircraftProfile(
      id: 'fenix_a320',
      name: 'Fenix A320',
      panels: <String, _PanelEndpoint>{
        'overhead': _PanelEndpoint(port: 9091, path: ''),
        'mcdu': _PanelEndpoint(port: 8083, path: '/#/mcdu'),
        'efb': _PanelEndpoint(port: 8083, path: ''),
      },
    ),
  ];

  final List<GlobalKey> _tabKeys = <GlobalKey>[
    GlobalKey(),
    GlobalKey(),
    GlobalKey(),
  ];

  // 0 = OVERHEAD (Default), 1 = MCDU, 2 = EFB
  int _selectedTab = 0;
  final List<bool> _mountedTabs = <bool>[false, false, false];
  bool _stateLoaded = false;

  List<_AircraftProfile> _profiles =
      List<_AircraftProfile>.from(_kDefaultProfiles);
  final Map<String, String> _selectedIds = <String, String>{};

  @override
  void initState() {
    super.initState();
    _initStateAndSync();
  }

  Future<void> _initStateAndSync() async {
    await _loadLocalState();
    if (!mounted) return;
    _fetchRemoteConfig();
  }

  String? get _cleanPcIp {
    final String? raw = widget.pcIp;
    if (raw == null) return null;
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    return trimmed;
  }

  Future<void> _loadLocalState() async {
    int restoredTab = 0;
    final Map<String, String> restoredSelections = <String, String>{};
    List<_AircraftProfile> mergedProfiles =
        List<_AircraftProfile>.from(_kDefaultProfiles);

    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      final int? savedTab = prefs.getInt(_kActiveTabKey);
      if (savedTab != null && savedTab >= 0 && savedTab < _kTabIds.length) {
        restoredTab = savedTab;
      }

      for (final String tabId in _kTabIds) {
        final String? savedId = prefs.getString('$_kSelPrefix$tabId');
        if (savedId != null && savedId.isNotEmpty) {
          restoredSelections[tabId] = savedId;
        }
      }

      final String? cachedJson = prefs.getString(_kCacheKey);
      if (cachedJson != null && cachedJson.isNotEmpty) {
        final List<_AircraftPatch>? patches = _parsePatchesJson(cachedJson);
        if (patches != null) {
          mergedProfiles = _mergeProfiles(_kDefaultProfiles, patches);
        }
      }
    } catch (e) {
      debugPrint('AircraftWebView local load error: $e');
    }

    if (!mounted) return;
    setState(() {
      _selectedTab = restoredTab;
      _mountedTabs[restoredTab] = true;
      _selectedIds
        ..clear()
        ..addAll(restoredSelections);
      _profiles = mergedProfiles;
      _stateLoaded = true;
    });
  }

  Future<void> _fetchRemoteConfig() async {
    HttpClient? client;
    try {
      final Uri baseUri = Uri.parse(_kConfigUrl);
      final Map<String, String> query =
          Map<String, String>.from(baseUri.queryParameters);
      query['t'] = DateTime.now().millisecondsSinceEpoch.toString();
      final Uri requestUri = baseUri.replace(queryParameters: query);

      client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
      final HttpClientRequest request = await client.getUrl(requestUri);
      request.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
      final HttpClientResponse response =
          await request.close().timeout(const Duration(seconds: 6));

      if (response.statusCode == HttpStatus.ok) {
        final String body = await response.transform(utf8.decoder).join();
        final List<_AircraftPatch>? patches = _parsePatchesJson(body);
        if (patches != null) {
          final SharedPreferences prefs = await SharedPreferences.getInstance();
          await prefs.setString(_kCacheKey, body);

          final List<_AircraftProfile> merged =
              _mergeProfiles(_kDefaultProfiles, patches);
          if (!mounted) return;
          setState(() {
            _profiles = merged;
          });
        }
      } else {
        debugPrint('AircraftWebView config HTTP ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('AircraftWebView config fetch error: $e');
    } finally {
      client?.close(force: true);
    }
  }

  List<_AircraftPatch>? _parsePatchesJson(String raw) {
    try {
      final dynamic decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final dynamic list = decoded['aircrafts'];
      if (list is! List) return null;

      final List<_AircraftPatch> patches = <_AircraftPatch>[];
      for (final dynamic item in list) {
        if (item is Map) {
          final _AircraftPatch? patch =
              _AircraftPatch.fromJson(Map<String, dynamic>.from(item));
          if (patch != null) {
            patches.add(patch);
          }
        }
      }
      return patches;
    } catch (e) {
      debugPrint('AircraftWebView JSON parse error: $e');
      return null;
    }
  }

  List<_AircraftProfile> _mergeProfiles(
    List<_AircraftProfile> defaults,
    List<_AircraftPatch> patches,
  ) {
    final Map<String, _AircraftProfile> byId = <String, _AircraftProfile>{};
    for (final _AircraftProfile def in defaults) {
      byId[def.id] = _AircraftProfile(
        id: def.id,
        name: def.name,
        panels: Map<String, _PanelEndpoint>.from(def.panels),
      );
    }

    for (final _AircraftPatch patch in patches) {
      final _AircraftProfile? existing = byId[patch.id];

      if (patch.disabled) {
        byId.remove(patch.id);
        continue;
      }

      if (existing != null) {
        final Map<String, _PanelEndpoint> updatedPanels =
            Map<String, _PanelEndpoint>.from(existing.panels);
        patch.panelPatches.forEach((String key, _PanelEndpoint? endpoint) {
          if (endpoint == null) {
            updatedPanels.remove(key);
          } else {
            updatedPanels[key] = endpoint;
          }
        });

        if (updatedPanels.isEmpty) {
          byId.remove(patch.id);
        } else {
          final String? overrideName = patch.name;
          byId[patch.id] = _AircraftProfile(
            id: existing.id,
            name: (overrideName != null && overrideName.isNotEmpty)
                ? overrideName
                : existing.name,
            panels: updatedPanels,
          );
        }
      } else {
        final String? newName = patch.name;
        if (newName == null || newName.isEmpty) continue;

        final Map<String, _PanelEndpoint> newPanels =
            <String, _PanelEndpoint>{};
        patch.panelPatches.forEach((String key, _PanelEndpoint? endpoint) {
          if (endpoint != null) {
            newPanels[key] = endpoint;
          }
        });

        if (newPanels.isNotEmpty) {
          byId[patch.id] = _AircraftProfile(
            id: patch.id,
            name: newName,
            panels: newPanels,
          );
        }
      }
    }

    return byId.values.toList();
  }

  List<_AircraftProfile> _profilesForTab(String tabId) {
    return _profiles
        .where((_AircraftProfile p) => p.panels.containsKey(tabId))
        .toList();
  }

  _AircraftProfile? _activeProfileForTab(String tabId) {
    final List<_AircraftProfile> options = _profilesForTab(tabId);
    if (options.isEmpty) return null;

    final String? savedId = _selectedIds[tabId];
    if (savedId != null && savedId.isNotEmpty) {
      for (final _AircraftProfile p in options) {
        if (p.id == savedId) return p;
      }
    }
    return options.first;
  }

  String? _activeUrlForTab(String tabId) {
    final _AircraftProfile? profile = _activeProfileForTab(tabId);
    if (profile == null) return null;
    final _PanelEndpoint? endpoint = profile.panels[tabId];
    if (endpoint == null) return null;
    return endpoint.resolveUrl(_cleanPcIp);
  }

  Future<void> _selectProfile(String tabId, String profileId) async {
    if (_selectedIds[tabId] == profileId) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedIds[tabId] = profileId;
    });
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_kSelPrefix$tabId', profileId);
    } catch (e) {
      debugPrint('AircraftWebView save profile error: $e');
    }
  }

  Future<void> _switchTab(int index) async {
    if (_selectedTab == index) {
      final String tabId = _kTabIds[index];
      final List<_AircraftProfile> options = _profilesForTab(tabId);
      if (options.length > 1) {
        await _openAircraftDropdown(index);
      }
      return;
    }

    HapticFeedback.selectionClick();
    setState(() {
      _selectedTab = index;
      _mountedTabs[index] = true;
    });

    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kActiveTabKey, index);
    } catch (e) {
      debugPrint('AircraftWebView save tab error: $e');
    }
  }

  Future<void> _openAircraftDropdown(int tabIndex) async {
    final BuildContext? tabCtx = _tabKeys[tabIndex].currentContext;
    if (tabCtx == null) return;
    final RenderObject? renderObj = tabCtx.findRenderObject();
    if (renderObj is! RenderBox || !renderObj.hasSize) return;

    final String tabId = _kTabIds[tabIndex];
    final List<_AircraftProfile> options = _profilesForTab(tabId);
    if (options.length <= 1) return;

    final _AircraftProfile? active = _activeProfileForTab(tabId);
    final Offset tabOffset = renderObj.localToGlobal(Offset.zero);
    final Size tabSize = renderObj.size;
    final MediaQueryData mq = MediaQuery.of(context);
    final Size screenSize = mq.size;

    final double maxAvailableWidth = screenSize.width - 24.0;
    final double menuWidth = maxAvailableWidth <= 200.0
        ? maxAvailableWidth
        : (screenSize.width * 0.58).clamp(200.0, 260.0);

    final double maxLeft = screenSize.width - menuWidth - 12.0;
    final double left =
        tabOffset.dx.clamp(12.0, maxLeft < 12.0 ? 12.0 : maxLeft);

    final double minTop = mq.padding.top + 8.0;
    final double maxTop = screenSize.height - mq.padding.bottom - 76.0;
    final double top = (tabOffset.dy + tabSize.height + 6.0)
        .clamp(minTop, maxTop < minTop ? minTop : maxTop);

    final double remainingHeight =
        screenSize.height - top - mq.padding.bottom - 16.0;
    final double maxMenuHeight = remainingHeight < 60.0
        ? 60.0
        : (remainingHeight > 320.0 ? 320.0 : remainingHeight);

    HapticFeedback.selectionClick();

    final String? chosenId = await showGeneralDialog<String>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss aircraft menu',
      barrierColor: Colors.black.withOpacity(0.28),
      transitionDuration: const Duration(milliseconds: 160),
      pageBuilder: (
        BuildContext dialogContext,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
      ) {
        return Material(
          type: MaterialType.transparency,
          child: Stack(
            children: <Widget>[
              Positioned(
                top: top,
                left: left,
                width: menuWidth,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: maxMenuHeight),
                  child: Container(
                    decoration: BoxDecoration(
                      color: _kSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _kBorder,
                        width: 1,
                      ),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: Colors.black.withOpacity(0.55),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(11),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
                              child: Text(
                                'SELECT AIRCRAFT',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: _kMuted.withOpacity(0.8),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.9,
                                ),
                              ),
                            ),
                            ...options.map((_AircraftProfile profile) {
                              final bool isSelected = profile.id == active?.id;
                              return InkWell(
                                onTap: () =>
                                    Navigator.of(dialogContext).pop(profile.id),
                                splashColor: _kAccent.withOpacity(0.18),
                                highlightColor: _kAccent.withOpacity(0.10),
                                child: Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: isSelected
                                        ? LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: <Color>[
                                              _kAccent.withOpacity(0.22),
                                              _kCyan.withOpacity(0.10),
                                            ],
                                          )
                                        : null,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: isSelected
                                          ? _kAccent.withOpacity(0.55)
                                          : Colors.transparent,
                                      width: 0.9,
                                    ),
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      Container(
                                        width: 14,
                                        height: 14,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: isSelected
                                                ? _kCyan
                                                : _kMuted.withOpacity(0.45),
                                            width: isSelected ? 1.5 : 1.2,
                                          ),
                                        ),
                                        child: isSelected
                                            ? Container(
                                                width: 6,
                                                height: 6,
                                                decoration: BoxDecoration(
                                                  color: _kCyan,
                                                  shape: BoxShape.circle,
                                                  boxShadow: <BoxShadow>[
                                                    BoxShadow(
                                                      color: _kCyan
                                                          .withOpacity(0.8),
                                                      blurRadius: 6,
                                                    ),
                                                  ],
                                                ),
                                              )
                                            : null,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          profile.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: isSelected
                                                ? Colors.white
                                                : _kMuted,
                                            fontSize: 13,
                                            fontWeight: isSelected
                                                ? FontWeight.w800
                                                : FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
      transitionBuilder: (
        BuildContext dialogContext,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
        Widget child,
      ) {
        final Animation<double> curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: child,
        );
      },
    );

    if (chosenId != null && mounted) {
      await _selectProfile(tabId, chosenId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final bool hasPcIp = _cleanPcIp != null;

    return SizedBox(
      width: widget.width ?? double.infinity,
      height: widget.height ?? double.infinity,
      child: Container(
        color: _kBg,
        child: Column(
          children: <Widget>[
            // Top Avionics Mode Switcher Banner (exact original height preserved)
            SafeArea(
              top: true,
              left: true,
              right: true,
              bottom: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  isLandscape ? 10 : 12,
                  isLandscape ? 4 : 6,
                  isLandscape ? 10 : 12,
                  isLandscape ? 4 : 6,
                ),
                child: _buildTopModeSwitcher(compact: isLandscape),
              ),
            ),

            // Active WebView Pane (All 3 isolated and preserved inside IndexedStack)
            Expanded(
              child: _stateLoaded
                  ? IndexedStack(
                      index: _selectedTab,
                      children: <Widget>[
                        _buildPane(0, hasPcIp: hasPcIp),
                        _buildPane(1, hasPcIp: hasPcIp),
                        _buildPane(2, hasPcIp: hasPcIp),
                      ],
                    )
                  : const ColoredBox(color: _kBg),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPane(int index, {required bool hasPcIp}) {
    if (!_mountedTabs[index]) {
      return const SizedBox.shrink();
    }
    final String tabId = _kTabIds[index];
    final _AircraftProfile? active = _activeProfileForTab(tabId);
    return _PanelWebViewPane(
      key: ValueKey<String>('aircraft_${tabId}_webview_pane'),
      label: _kTabLabels[index],
      aircraftName: active?.name ?? 'Aircraft Panel',
      initialUrl: _activeUrlForTab(tabId),
      hasPcIp: hasPcIp,
      isActive: _selectedTab == index,
    );
  }

  Widget _buildTopModeSwitcher({required bool compact}) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool useStacked = !compact && constraints.maxWidth < 560;

        return Container(
          height: compact ? 34 : 40,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: _kSurface,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: _kBorder,
              width: 1,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withOpacity(0.35),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                  child: _buildTabItem(0,
                      compact: compact, useStacked: useStacked)),
              const SizedBox(width: 4),
              Expanded(
                  child: _buildTabItem(1,
                      compact: compact, useStacked: useStacked)),
              const SizedBox(width: 4),
              Expanded(
                  child: _buildTabItem(2,
                      compact: compact, useStacked: useStacked)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTabItem(
    int index, {
    required bool compact,
    required bool useStacked,
  }) {
    final String tabId = _kTabIds[index];
    final List<_AircraftProfile> options = _profilesForTab(tabId);
    final _AircraftProfile? active = _activeProfileForTab(tabId);

    return _buildSwitcherTab(
      tabKey: _tabKeys[index],
      label: _kTabLabels[index],
      icon: _kTabIcons[index],
      aircraftName: active?.name,
      hasMultipleAircraft: options.length > 1,
      selected: _selectedTab == index,
      compact: compact,
      useStacked: useStacked,
      onTap: () => _switchTab(index),
    );
  }

  Widget _buildSwitcherTab({
    required GlobalKey tabKey,
    required String label,
    required IconData icon,
    required String? aircraftName,
    required bool hasMultipleAircraft,
    required bool selected,
    required bool compact,
    required bool useStacked,
    required VoidCallback onTap,
  }) {
    final bool showAircraftName =
        selected && aircraftName != null && aircraftName.isNotEmpty;

    return GestureDetector(
      key: tabKey,
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding:
            EdgeInsets.symmetric(horizontal: useStacked && selected ? 5 : 4),
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    _kAccent.withOpacity(0.28),
                    _kCyan.withOpacity(0.14),
                  ],
                )
              : null,
          color: selected ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? _kAccent.withOpacity(0.9) : Colors.transparent,
            width: 1.1,
          ),
          boxShadow: selected
              ? <BoxShadow>[
                  BoxShadow(
                    color: _kAccent.withOpacity(0.30),
                    blurRadius: 10,
                    spreadRadius: 0.5,
                  ),
                ]
              : null,
        ),
        child: showAircraftName && useStacked
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.only(right: 5),
                    decoration: BoxDecoration(
                      color: _kCyan,
                      shape: BoxShape.circle,
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: _kCyan.withOpacity(0.8),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.8,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.55,
                              height: 1.05,
                            ),
                          ),
                          const SizedBox(height: 1.5),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 82),
                                child: Text(
                                  aircraftName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: _kCyan,
                                    fontSize: 8.6,
                                    fontWeight: FontWeight.w700,
                                    height: 1.05,
                                  ),
                                ),
                              ),
                              if (hasMultipleAircraft)
                                const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 11,
                                  color: _kCyan,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: selected ? 6 : 0,
                    height: selected ? 6 : 0,
                    margin: EdgeInsets.only(right: selected ? 6 : 0),
                    decoration: BoxDecoration(
                      color: _kCyan,
                      shape: BoxShape.circle,
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: _kCyan.withOpacity(0.8),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    icon,
                    size: compact ? 13.5 : 15,
                    color: selected ? Colors.white : _kMuted,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: showAircraftName
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                label,
                                maxLines: 1,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: compact ? 10 : 11.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.7,
                                ),
                              ),
                              Text(
                                ' · ',
                                style: TextStyle(
                                  color: _kMuted,
                                  fontSize: compact ? 10 : 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  aircraftName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: _kCyan,
                                    fontSize: compact ? 9.8 : 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (hasMultipleAircraft) ...<Widget>[
                                const SizedBox(width: 2),
                                Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: compact ? 13 : 14,
                                  color: _kCyan,
                                ),
                              ],
                            ],
                          )
                        : Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: selected ? Colors.white : _kMuted,
                              fontSize: compact ? 10 : 11.5,
                              fontWeight:
                                  selected ? FontWeight.w900 : FontWeight.w700,
                              letterSpacing: 0.7,
                            ),
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}

// ============================================================================
// AIRCRAFT PROFILE & ENDPOINT MODELS
// ============================================================================

class _PanelEndpoint {
  const _PanelEndpoint({
    this.scheme = 'http',
    this.port,
    this.path = '',
    this.directUrl,
  });

  final String scheme;
  final int? port;
  final String path;
  final String? directUrl;

  static _PanelEndpoint? fromJson(Map<String, dynamic> json) {
    if (json['enabled'] == false) return null;

    final String? rawUrl = json['url']?.toString().trim();
    if (rawUrl != null && rawUrl.isNotEmpty) {
      return _PanelEndpoint(directUrl: rawUrl);
    }

    final dynamic rawPort = json['port'];
    final int? parsedPort = rawPort is int
        ? rawPort
        : int.tryParse(rawPort?.toString().trim() ?? '');
    if (parsedPort == null) return null;

    final String? rawScheme = json['scheme']?.toString().trim();
    final String rawPath = json['path']?.toString().trim() ?? '';

    return _PanelEndpoint(
      scheme: (rawScheme != null && rawScheme.isNotEmpty) ? rawScheme : 'http',
      port: parsedPort,
      path: rawPath,
    );
  }

  String? resolveUrl(String? pcIp) {
    final String? direct = directUrl;
    if (direct != null && direct.isNotEmpty) return direct;

    final int? targetPort = port;
    if (pcIp == null || pcIp.isEmpty || targetPort == null) return null;

    final String normalizedPath;
    if (path.isEmpty) {
      normalizedPath = '';
    } else if (path.startsWith('/') ||
        path.startsWith('?') ||
        path.startsWith('#')) {
      normalizedPath = path;
    } else {
      normalizedPath = '/$path';
    }

    return '$scheme://$pcIp:$targetPort$normalizedPath';
  }
}

class _AircraftProfile {
  const _AircraftProfile({
    required this.id,
    required this.name,
    required this.panels,
  });

  final String id;
  final String name;
  final Map<String, _PanelEndpoint> panels;
}

class _AircraftPatch {
  const _AircraftPatch({
    required this.id,
    required this.disabled,
    required this.name,
    required this.panelPatches,
  });

  final String id;
  final bool disabled;
  final String? name;
  final Map<String, _PanelEndpoint?> panelPatches;

  static _AircraftPatch? fromJson(Map<String, dynamic> json) {
    final String id = json['id']?.toString().trim() ?? '';
    if (id.isEmpty) return null;

    final bool disabled = json['enabled'] == false;
    final String? rawName = json['name']?.toString().trim();
    final String? name =
        (rawName != null && rawName.isNotEmpty) ? rawName : null;

    final Map<String, _PanelEndpoint?> panelPatches =
        <String, _PanelEndpoint?>{};
    for (final String key in const <String>['overhead', 'mcdu', 'efb']) {
      if (json.containsKey(key)) {
        final dynamic rawPanel = json[key];
        if (rawPanel is Map) {
          panelPatches[key] =
              _PanelEndpoint.fromJson(Map<String, dynamic>.from(rawPanel));
        } else {
          panelPatches[key] = null;
        }
      }
    }

    return _AircraftPatch(
      id: id,
      disabled: disabled,
      name: name,
      panelPatches: panelPatches,
    );
  }
}

// ============================================================================
// UNIFIED WEBVIEW PANE (EXACT ORIGINAL WEBVIEW CONFIG + AUTO-CHECK WAITING UI)
// ============================================================================

enum _PaneState { connecting, loaded, waiting }

class _PanelWebViewPane extends StatefulWidget {
  const _PanelWebViewPane({
    super.key,
    required this.label,
    required this.aircraftName,
    required this.hasPcIp,
    required this.isActive,
    this.initialUrl,
  });

  final String label;
  final String aircraftName;
  final bool hasPcIp;
  final bool isActive;
  final String? initialUrl;

  @override
  State<_PanelWebViewPane> createState() => _PanelWebViewPaneState();
}

class _PanelWebViewPaneState extends State<_PanelWebViewPane>
    with WidgetsBindingObserver {
  // Exact original palette only
  static const Color _kBg = Color(0xFF0B111A);
  static const Color _kSurface = Color(0xFF09111B);
  static const Color _kBorder = Color(0xFF223349);
  static const Color _kAccent = Color(0xFF639DF0);
  static const Color _kCyan = Color(0xFF38BDF8);
  static const Color _kMuted = Color(0xFF8EA4BE);

  late final WebViewController _controller;

  bool _controllerReady = false;
  bool _appResumed = true;
  bool _loadFailed = false;
  bool _isChecking = false;
  int _attemptToken = 0;
  String? _lastLoadedUrl;
  _PaneState _paneState = _PaneState.connecting;

  Timer? _retryTimer;
  Timer? _loadTimeoutTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    late final PlatformWebViewControllerCreationParams params;
    if (WebViewPlatform.instance is WebKitWebViewPlatform) {
      params = WebKitWebViewControllerCreationParams(
        allowsInlineMediaPlayback: true,
        mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
      );
    } else {
      params = const PlatformWebViewControllerCreationParams();
    }

    _controller = WebViewController.fromPlatformCreationParams(params);
    _initializeWebView();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _appResumed = true;
      if (widget.isActive && _paneState == _PaneState.waiting) {
        _startCheck(showConnecting: false);
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _appResumed = false;
      _stopAutoRetry();
    }
  }

  @override
  void didUpdateWidget(covariant _PanelWebViewPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    final String? newUrl = widget.initialUrl?.trim();
    final String? oldUrl = oldWidget.initialUrl?.trim();

    if (newUrl != oldUrl || widget.hasPcIp != oldWidget.hasPcIp) {
      _startCheck(showConnecting: true);
    } else if (widget.isActive != oldWidget.isActive) {
      if (widget.isActive) {
        if (_paneState == _PaneState.waiting) {
          _startCheck(showConnecting: false);
        }
      } else {
        _stopAutoRetry();
      }
    }
  }

  @override
  void dispose() {
    _attemptToken++;
    _stopAutoRetry();
    _loadTimeoutTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _initializeWebView() async {
    // Disable WebView zoom before loading the page.
    await _controller.enableZoom(false);

    await _controller.setJavaScriptMode(
      JavaScriptMode.unrestricted,
    );

    await _controller.setBackgroundColor(
      const Color(0x00000000),
    );

    await _controller.setNavigationDelegate(
      NavigationDelegate(
        onPageStarted: (String url) {
          debugPrint('${widget.label} WebView Started: $url');
        },
        onPageFinished: (String url) {
          _handlePageFinished(url);
        },
        onWebResourceError: (WebResourceError error) {
          _handleWebResourceError(error);
        },
      ),
    );

    if (!mounted) return;
    _controllerReady = true;
    await _startCheck(showConnecting: true);
  }

  void _stopAutoRetry() {
    _retryTimer?.cancel();
    _retryTimer = null;
  }

  void _scheduleNextAutoCheck() {
    _stopAutoRetry();
    final String? url = widget.initialUrl?.trim();
    if (!mounted ||
        !widget.isActive ||
        !_appResumed ||
        url == null ||
        url.isEmpty) {
      return;
    }

    _retryTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted ||
          !widget.isActive ||
          !_appResumed ||
          _paneState != _PaneState.waiting) {
        return;
      }
      _startCheck(showConnecting: false);
    });
  }

  void _startLoadTimeout(int token) {
    _loadTimeoutTimer?.cancel();
    _loadTimeoutTimer = Timer(const Duration(seconds: 12), () {
      if (!mounted || token != _attemptToken) return;
      if (_paneState == _PaneState.connecting) {
        _loadFailed = true;
        setState(() {
          _paneState = _PaneState.waiting;
          _isChecking = false;
        });
        _scheduleNextAutoCheck();
      }
    });
  }

  bool _isSameDocumentFragmentChange(String prevUrl, String nextUrl) {
    final Uri? prev = Uri.tryParse(prevUrl);
    final Uri? next = Uri.tryParse(nextUrl);
    if (prev == null || next == null) return false;
    return prev.scheme == next.scheme &&
        prev.host == next.host &&
        prev.port == next.port &&
        prev.path == next.path &&
        prev.query == next.query &&
        prev.fragment != next.fragment;
  }

  Future<bool> _isEndpointReachable(String url) async {
    final Uri? uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty) return false;

    final int port =
        uri.hasPort ? uri.port : (uri.scheme == 'https' ? 443 : 80);
    Socket? socket;
    try {
      socket = await Socket.connect(
        uri.host,
        port,
        timeout: const Duration(milliseconds: 1800),
      );
      return true;
    } catch (_) {
      return false;
    } finally {
      socket?.destroy();
    }
  }

  Future<void> _startCheck({required bool showConnecting}) async {
    if (!_controllerReady) return;

    final int token = ++_attemptToken;
    _stopAutoRetry();
    _loadTimeoutTimer?.cancel();

    final String? url = widget.initialUrl?.trim();
    if (url == null || url.isEmpty) {
      if (mounted) {
        setState(() {
          _paneState = _PaneState.waiting;
          _isChecking = false;
        });
      }
      return;
    }

    if (mounted) {
      setState(() {
        if (showConnecting) {
          _paneState = _PaneState.connecting;
        }
        _isChecking = true;
      });
    }

    final bool reachable = await _isEndpointReachable(url);
    if (!mounted || token != _attemptToken) return;

    if (!reachable) {
      setState(() {
        _paneState = _PaneState.waiting;
        _isChecking = false;
      });
      _scheduleNextAutoCheck();
      return;
    }

    final String? prevUrl = _lastLoadedUrl;
    final bool fragmentOnly =
        prevUrl != null && _isSameDocumentFragmentChange(prevUrl, url);

    _loadFailed = false;
    _lastLoadedUrl = url;

    setState(() {
      _paneState = _PaneState.connecting;
      _isChecking = false;
    });

    try {
      await _controller.loadRequest(Uri.parse(url));
    } catch (e) {
      debugPrint('${widget.label} WebView load error: $e');
      if (!mounted || token != _attemptToken) return;
      _loadFailed = true;
      setState(() {
        _paneState = _PaneState.waiting;
        _isChecking = false;
      });
      _scheduleNextAutoCheck();
      return;
    }

    if (!mounted || token != _attemptToken) return;

    if (fragmentOnly && !_loadFailed) {
      setState(() {
        _paneState = _PaneState.loaded;
      });
    } else {
      _startLoadTimeout(token);
    }
  }

  void _handlePageFinished(String finishedUrl) {
    if (!mounted || _loadFailed || _paneState != _PaneState.connecting) {
      return;
    }
    if (finishedUrl == 'about:blank' ||
        finishedUrl.startsWith('chrome-error:') ||
        finishedUrl.startsWith('data:text/html')) {
      return;
    }
    _loadTimeoutTimer?.cancel();
    setState(() {
      _paneState = _PaneState.loaded;
      _isChecking = false;
    });
  }

  void _handleWebResourceError(WebResourceError error) {
    debugPrint('${widget.label} WebView Error: ${error.description}');
    if (error.isForMainFrame != true) return;
    _loadTimeoutTimer?.cancel();
    _loadFailed = true;
    if (!mounted) return;
    setState(() {
      _paneState = _PaneState.waiting;
      _isChecking = false;
    });
    _scheduleNextAutoCheck();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        WebViewWidget(controller: _controller),
        if (_paneState == _PaneState.connecting)
          ColoredBox(
            color: _kBg,
            child: Center(
              child: SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: _kCyan.withOpacity(0.85),
                ),
              ),
            ),
          ),
        if (_paneState == _PaneState.waiting)
          ColoredBox(
            color: _kBg,
            child: _buildWaitingView(context),
          ),
      ],
    );
  }

  Widget _buildWaitingView(BuildContext context) {
    final bool isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final bool missingIp = !widget.hasPcIp ||
        widget.initialUrl == null ||
        widget.initialUrl!.trim().isEmpty;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool compactCard = isLandscape || constraints.maxHeight < 460;
        final double cardWidth = constraints.maxWidth > 420
            ? (constraints.maxWidth * 0.86).clamp(300.0, 440.0)
            : constraints.maxWidth * 0.90;

        return Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: 14,
              vertical: compactCard ? 10 : 20,
            ),
            child: Container(
              width: cardWidth,
              padding: EdgeInsets.symmetric(
                horizontal: compactCard ? 18 : 22,
                vertical: compactCard ? 16 : 26,
              ),
              decoration: BoxDecoration(
                color: _kSurface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: _kBorder,
                  width: 1,
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: Colors.black.withOpacity(0.45),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  // Radar icon badge
                  Container(
                    width: compactCard ? 46 : 64,
                    height: compactCard ? 46 : 64,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _kBg,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _kCyan.withOpacity(0.85),
                        width: 1.5,
                      ),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: _kCyan.withOpacity(0.28),
                          blurRadius: 16,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.wifi_tethering_rounded,
                      size: compactCard ? 24 : 32,
                      color: _kCyan,
                    ),
                  ),
                  SizedBox(height: compactCard ? 10 : 18),

                  // Title
                  Text(
                    'Waiting for Aircraft Panel',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: compactCard ? 16 : 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                    ),
                  ),
                  SizedBox(height: compactCard ? 5 : 8),

                  // Subtitle (no IP / no port exposed)
                  Text(
                    missingIp
                        ? 'No PC IP configured yet.\nSet your PC IP in the app to connect ${widget.aircraftName}.'
                        : 'No response from ${widget.aircraftName} yet.\nIt will open automatically as soon as it\'s ready.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _kMuted,
                      fontSize: compactCard ? 11.5 : 13,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                    ),
                  ),
                  SizedBox(height: compactCard ? 10 : 14),

                  // Status pill
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: compactCard ? 11 : 13,
                      vertical: compactCard ? 4 : 6,
                    ),
                    decoration: BoxDecoration(
                      color: _kBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _kBorder,
                        width: 0.9,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: _kCyan,
                            shape: BoxShape.circle,
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: _kCyan.withOpacity(0.8),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          missingIp
                              ? 'PC IP required'
                              : (_isChecking
                                  ? 'Checking connection...'
                                  : 'Auto-checking connection...'),
                          style: TextStyle(
                            color: _kCyan,
                            fontSize: compactCard ? 10.5 : 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: compactCard ? 10 : 16),

                  // Checklist box
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: compactCard ? 12 : 14,
                      vertical: compactCard ? 9 : 12,
                    ),
                    decoration: BoxDecoration(
                      color: _kBg,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: _kBorder.withOpacity(0.9),
                        width: 0.9,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _buildChecklistRow(
                          'Simulator & aircraft are loaded',
                          compact: compactCard,
                        ),
                        SizedBox(height: compactCard ? 5 : 8),
                        _buildChecklistRow(
                          'Bridge or panel tool is running on your PC',
                          compact: compactCard,
                        ),
                        SizedBox(height: compactCard ? 5 : 8),
                        _buildChecklistRow(
                          'Both devices are on the same Wi-Fi',
                          compact: compactCard,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: compactCard ? 12 : 18),

                  // Retry Now button
                  GestureDetector(
                    onTap: _isChecking
                        ? null
                        : () {
                            HapticFeedback.selectionClick();
                            _startCheck(showConnecting: false);
                          },
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      width: double.infinity,
                      height: compactCard ? 36 : 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: <Color>[
                            _kAccent.withOpacity(0.32),
                            _kCyan.withOpacity(0.18),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _kAccent.withOpacity(0.9),
                          width: 1.1,
                        ),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: _kAccent.withOpacity(0.28),
                            blurRadius: 12,
                            spreadRadius: 0.4,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          if (_isChecking)
                            const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.8,
                                color: Colors.white,
                              ),
                            )
                          else
                            const Icon(
                              Icons.refresh_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                          const SizedBox(width: 7),
                          Text(
                            _isChecking ? 'Checking...' : 'Retry Now',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: compactCard ? 12.5 : 13.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: compactCard ? 8 : 11),

                  // Bottom note
                  Text(
                    'Need setup steps? Check in-app documentation',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _kMuted.withOpacity(0.75),
                      fontSize: compactCard ? 10 : 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildChecklistRow(String text, {required bool compact}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Icon(
          Icons.circle_outlined,
          size: compact ? 11 : 12.5,
          color: _kMuted.withOpacity(0.8),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: Colors.white.withOpacity(0.85),
              fontSize: compact ? 11 : 12.2,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
