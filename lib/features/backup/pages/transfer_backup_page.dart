import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/backup_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

class TransferBackupPage extends StatefulWidget {
  const TransferBackupPage({super.key});

  @override
  _TransferBackupPageState createState() => _TransferBackupPageState();
}

class _TransferBackupPageState extends State<TransferBackupPage>
    with SingleTickerProviderStateMixin {
  // ─── State ───────────────────────────────────────────────────────────────────
  String? _deviceName;
  final Strategy strategy = Strategy.P2P_STAR;

  Map<String, ConnectionInfo> endpointMap = {};
  late String status;
  _Mode _mode = _Mode.idle;

  // Progression réception
  String? _pendingUri;
  AppProgressDialog? _progressDialog;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  // ─── Init ────────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    status = i18n().transfer_ready;
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _loadDeviceName();
    _checkPermissions();
  }

  Future<void> _loadDeviceName() async {
    String name = i18n().transfer_unknown_device;
    try {
      final result = await Process.run('getprop', ['net.hostname']);
      final hostname = result.stdout.toString().trim();
      if (hostname.isNotEmpty && hostname != 'localhost') {
        name = hostname;
      } else {
        final btResult = await Process.run(
            'settings', ['get', 'global', 'bluetooth_name']);
        final btName = btResult.stdout.toString().trim();
        if (btName.isNotEmpty && btName != 'null') {
          name = btName;
        } else {
          final model =
              await Process.run('getprop', ['ro.product.model']);
          final modelName = model.stdout.toString().trim();
          if (modelName.isNotEmpty) name = modelName;
        }
      }
    } catch (_) {}
    setState(() => _deviceName = name);
  }

  Future<void> _checkPermissions() async {
    await [
      Permission.location,
      Permission.bluetooth,
      Permission.bluetoothAdvertise,
      Permission.bluetoothConnect,
      Permission.bluetoothScan,
      Permission.nearbyWifiDevices,
    ].request();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _stopNearby();
    super.dispose();
  }

  // ─── UI ──────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return AppPage(
      appBar: MainAppBar(title: i18n().transfer_title),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s20, vertical: AppSpacing.s16),
          child: Column(
            children: [
              _buildDeviceCard(colorScheme),
              const SizedBox(height: AppSpacing.s20),
              _buildActionButtons(colorScheme),
              const SizedBox(height: AppSpacing.s20),
              Expanded(child: _buildEndpointList(colorScheme)),
              _buildStopButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDeviceCard(ColorScheme cs) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [cs.primaryContainer, cs.secondaryContainer],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.r20),
        boxShadow: [
          BoxShadow(
            color: cs.primary.withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppSpacing.s20),
      child: Row(
        children: [
          _mode == _Mode.idle
              ? Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.smartphone, color: cs.primary, size: 28),
                )
              : ScaleTransition(
                  scale: _pulseAnim,
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: _mode == _Mode.advertising
                          ? Colors.green.withValues(alpha: 0.2)
                          : Theme.of(context).primaryColor.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _mode == _Mode.advertising
                          ? JwIcons.cloud_arrow_down
                          : JwIcons.cloud_arrow_up,
                      color: _mode == _Mode.advertising
                          ? Colors.green
                          : Theme.of(context).primaryColor,
                      size: 28,
                    ),
                  ),
                ),
          const SizedBox(width: AppSpacing.s16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _deviceName ?? "Chargement...",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: cs.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: AppSpacing.s4),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _modeColor(_mode),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s6),
                    Expanded(
                      child: Text(
                        status,
                        style: TextStyle(
                          fontSize: 12,
                          color: cs.onPrimaryContainer.withValues(alpha: 0.75),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _modeColor(_Mode m) {
    switch (m) {
      case _Mode.advertising:
        return Colors.green;
      case _Mode.discovering:
        return Theme.of(context).primaryColor;
      default:
        return Colors.grey;
    }
  }

  Widget _buildActionButtons(ColorScheme cs) {
    return Row(
      children: [
        Expanded(
          child: _ActionButton(
            icon: JwIcons.cloud_arrow_down,
            label: i18n().transfer_receive,
            sublabel: i18n().transfer_waiting_for_send,
            color: Colors.green,
            active: _mode == _Mode.advertising,
            onTap: _mode == _Mode.idle ? _startAdvertising : null,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _ActionButton(
            icon: JwIcons.cloud_arrow_up,
            label: i18n().transfer_send,
            sublabel: i18n().transfer_search_for_device,
            color: cs.primary,
            active: _mode == _Mode.discovering,
            onTap: _mode == _Mode.idle ? _startDiscovery : null,
          ),
        ),
      ],
    );
  }

  Widget _buildEndpointList(ColorScheme cs) {
    if (endpointMap.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_mode == _Mode.discovering)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s16),
                child: getLoadingWidget(size: 32, Theme.of(context).primaryColor)
              ),
            Icon(Icons.devices_other,
                size: 48, color: cs.outline.withValues(alpha: 0.4)),
            const SizedBox(height: AppSpacing.s12),
            Text(
              _mode == _Mode.discovering
                  ? i18n().transfer_searching_devices
                  : _mode == _Mode.advertising
                      ? i18n().transfer_waiting_for_connection
                      : i18n().transfer_tap_receive_or_send,
              textAlign: TextAlign.center,
              style: TextStyle(color: cs.outline, fontSize: 14),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: AppSpacing.s4, bottom: AppSpacing.s8),
          child: Text(
            i18n().transfer_devices_detected(endpointMap.length),
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: cs.outline,
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            itemCount: endpointMap.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.s8),
            itemBuilder: (context, index) {
              final id = endpointMap.keys.elementAt(index);
              final info = endpointMap[id]!;
              return _EndpointTile(
                name: info.endpointName,
                onConnect: () => _requestConnection(id),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStopButton() {
    if (_mode == _Mode.idle) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s8),
      child: TextButton.icon(
        onPressed: _stopAll,
        icon: const Icon(JwIcons.x_circle__fill),
        label: Text(i18n().action_playlist_end_stop),
        style: TextButton.styleFrom(foregroundColor: Colors.red[400]),
      ),
    );
  }

  // ─── Logique Nearby ───────────────────────────────────────────────────────────

  void _startAdvertising() async {
    // Ce nœud est le RECEVEUR : il advertise et attend passivement
    try {
      await Nearby().startAdvertising(
        _deviceName ?? i18n().transfer_device,
        strategy,
        onConnectionInitiated: (id, info) =>
            _onConnectionInit(id, info, isSender: false),
        onConnectionResult: (id, s) =>
            _onConnectionResult(id, s, isSender: false),
        onDisconnected: _onDisconnected,
        serviceId: "app.nodemse.everary",
      );
      setState(() {
        status = i18n().transfer_waiting_for_send_status;
        _mode = _Mode.advertising;
      });
    } catch (e) {
      setState(() => status = "Erreur : $e");
    }
  }

  void _startDiscovery() async {
    // Ce nœud est l'ENVOYEUR : il cherche puis envoie
    try {
      await Nearby().startDiscovery(
        _deviceName ?? i18n().transfer_device,
        strategy,
        onEndpointFound: (id, name, serviceId) {
          setState(() => endpointMap[id] = ConnectionInfo(name, id, true));
        },
        onEndpointLost: (id) => setState(() => endpointMap.remove(id)),
        serviceId: "app.nodemse.everary",
      );
      setState(() {
        status = i18n().transfer_searching_devices_status;
        _mode = _Mode.discovering;
      });
    } catch (e) {
      setState(() => status = "Erreur : $e");
    }
  }

  void _requestConnection(String id) {
    // Appelé uniquement côté envoyeur (Discoverer)
    Nearby().requestConnection(
      _deviceName ?? i18n().transfer_device,
      id,
      onConnectionInitiated: (id, info) =>
          _onConnectionInit(id, info, isSender: true),
      onConnectionResult: (id, s) =>
          _onConnectionResult(id, s, isSender: true),
      onDisconnected: _onDisconnected,
    );
    setState(
        () => status = "Connexion à ${endpointMap[id]?.endpointName}...");
  }

  void _onConnectionInit(String id, ConnectionInfo info,
      {required bool isSender}) {
    setState(() => endpointMap[id] = info);

    Nearby().acceptConnection(
      id,
      onPayLoadRecieved: (endpointId, payload) {
        // Seul le receveur (Advertiser, isSender=false) traite les fichiers
        if (isSender) return;
        _pendingUri = payload.uri;
        setState(() => status = i18n().transfer_receiving);
        _progressDialog?.close();
        _progressDialog = AppProgressDialog.show(
          context,
          title: i18n().transfer_receiving_status,
        );
      },
      onPayloadTransferUpdate: (endpointId, update) {
        final progress =
            "${formatFileSize(update.bytesTransferred)} / ${formatFileSize(update.totalBytes)}";

        if (!isSender) {
          // ── Côté RECEVEUR ──
          if (update.status == PayloadStatus.IN_PROGRESS) {
            _progressDialog?.update(update.bytesTransferred, update.totalBytes);
            setState(() => status = progress);
          } else if (update.status == PayloadStatus.SUCCESS) {
            final uri = _pendingUri;
            _pendingUri = null;
            _progressDialog?.close();
            _progressDialog = null;
            if (uri != null) _importBackup(uri);
          } else if (update.status == PayloadStatus.FAILURE ||
              update.status == PayloadStatus.CANCELED) {
            _pendingUri = null;
            _progressDialog?.close();
            _progressDialog = null;
            setState(() => status = "Échec du transfert");
          }
        } else {
          // ── Côté ENVOYEUR ──
          if (update.status == PayloadStatus.IN_PROGRESS) {
            setState(() => status = "Envoi : $progress");
          } else if (update.status == PayloadStatus.SUCCESS) {
            // Sauvegarde envoyée : plus de bouton stop, on ferme la page
            setState(() {
              status = i18n().transfer_file_sent;
              _mode = _Mode.idle;
            });
            showBottomMessage(i18n().transfer_file_sent);
            // Petit délai pour laisser le receveur recevoir sa confirmation de fin
            Future.delayed(const Duration(seconds: 1), _finishAndClose);
          } else if (update.status == PayloadStatus.FAILURE ||
              update.status == PayloadStatus.CANCELED) {
            setState(() => status = "Échec de l'envoi");
          }
        }
      },
    );
  }

  /// Connexion perdue : si une réception était en cours, on ferme le dialog
  /// pour ne pas le laisser bloqué à l'écran.
  void _onDisconnected(String id) {
    if (!mounted) return;
    final hadDialog = _progressDialog != null;
    _progressDialog?.close();
    _progressDialog = null;
    _pendingUri = null;
    setState(() {
      endpointMap.remove(id);
      if (hadDialog) status = "Échec du transfert";
    });
  }

  void _onConnectionResult(String id, Status connectionStatus,
      {required bool isSender}) {
    if (connectionStatus == Status.CONNECTED) {
      setState(
          () => status = "Connecté à ${endpointMap[id]?.endpointName}");
      // Seul l'ENVOYEUR déclenche l'envoi du fichier
      if (isSender) {
        _sendBackupFile(id);
      }
      // Le receveur attend passivement le payload entrant
    } else {
      setState(() => status = "Échec de connexion");
    }
  }

  void _stopNearby() {
    Nearby().stopAllEndpoints();
    Nearby().stopAdvertising();
    Nearby().stopDiscovery();
  }

  void _stopAll() {
    _stopNearby();
    _progressDialog?.close();
    _progressDialog = null;
    _pendingUri = null;
    setState(() {
      status = i18n().transfer_stopped;
      _mode = _Mode.idle;
      endpointMap.clear();
    });
  }

  // ─── Fichier ──────────────────────────────────────────────────────────────────
  void _sendBackupFile(String endpointId) async {
    setState(() => status = i18n().transfer_preparing_file);
    File? backupFile = await UserdataDatabase().exportBackup();
    if (backupFile == null || !await backupFile.exists()) {
      setState(() => status = "Erreur : Fichier introuvable");
      return;
    }
    try {
      await Nearby().sendFilePayload(endpointId, backupFile.path);
      setState(() =>
          status =
              "Envoi vers ${endpointMap[endpointId]?.endpointName}...");
    } catch (e) {
      setState(() => status = "Erreur d'envoi : $e");
    }
  }

  /// Même flux que la restauration locale / Google Drive : dialog de chargement,
  /// import, rafraîchissement, puis dialog « restauration réussie ».
  Future<void> _importBackup(String uri) async {
    final received = File('${PathService().tempDirectory.path}/transfer.jwlibrary');

    final success = await restoreBackup(
      context,
      received,
      prepare: () => Nearby().copyFileAndDeleteOriginal(uri, received.path),
    );

    if (await received.exists()) await received.delete();
    if (!mounted) return;

    if (success) {
      // Sauvegarde restaurée (dialog de succès déjà fermé) : on ferme la page
      _finishAndClose();
      return;
    }

    // Échec : on reste sur la page, sans bouton stop
    _stopNearby();
    setState(() {
      status = i18n().message_restore_failed;
      _mode = _Mode.idle;
      endpointMap.clear();
    });
  }

  /// Fin de transfert : arrête Nearby et ferme la page.
  void _finishAndClose() {
    if (!mounted) return;
    _stopNearby();
    Navigator.of(context).pop();
  }
}

// ─── Enum mode ─────────────────────────────────────────────────────────────────
enum _Mode { idle, advertising, discovering }

// ─── Widget bouton action ──────────────────────────────────────────────────────
class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sublabel;
  final Color color;
  final bool active;
  final VoidCallback? onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.sublabel,
    required this.color,
    required this.active,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null && !active;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: active
            ? color.withValues(alpha: 0.15)
            : disabled
                ? Colors.grey.withValues(alpha: 0.07)
                : color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.r18),
        border: Border.all(
          color: active ? color : Colors.transparent,
          width: 2,
        ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                )
              ]
            : [],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.r18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.r18),
          child: Padding(
            padding:
                const EdgeInsets.symmetric(vertical: AppSpacing.s20, horizontal: AppSpacing.s16),
            child: Column(
              children: [
                Icon(icon, size: 36, color: disabled ? Colors.grey : color),
                const SizedBox(height: AppSpacing.s10),
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: disabled ? Colors.grey : color,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  sublabel,
                  style: TextStyle(
                    fontSize: 11,
                    color: disabled
                        ? Colors.grey.withValues(alpha: 0.6)
                        : color.withValues(alpha: 0.7),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Widget ligne appareil détecté ────────────────────────────────────────────
class _EndpointTile extends StatelessWidget {
  final String name;
  final VoidCallback onConnect;

  const _EndpointTile({required this.name, required this.onConnect});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(AppRadius.r16),
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s4),
        leading: CircleAvatar(
          backgroundColor: cs.primaryContainer,
          child: Icon(Icons.smartphone, color: cs.primary, size: 20),
        ),
        title: Text(name,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle:
            const Text("À portée", style: TextStyle(fontSize: 12)),
        trailing: FilledButton(
          onPressed: onConnect,
          style: FilledButton.styleFrom(
            padding:
                const EdgeInsets.symmetric(horizontal: 18, vertical: AppSpacing.s8),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.r12)),
          ),
          child: const Text("Connecter"),
        ),
      ),
    );
  }
}