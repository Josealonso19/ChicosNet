import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const ChicosNetApp());
}

class ChicosNetApp extends StatelessWidget {
  const ChicosNetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0A0E21),
      ),
      home: const LoginPage(),
    );
  }
}

// ======================== LOGIN PAGE ========================
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _userController = TextEditingController();
  final _passController = TextEditingController();

  void _acceder() {
    if (_userController.text == "admin" && _passController.text == "1234") {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const DashboardHidrico()),
      );
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Acceso Denegado")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          padding: const EdgeInsets.all(30.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.water_drop, size: 80, color: Colors.cyanAccent),
              const SizedBox(height: 40),
              TextField(
                controller: _userController,
                decoration: const InputDecoration(
                  labelText: "Usuario",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: _passController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: "Contraseña",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.cyanAccent.shade700,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _acceder,
                  child: const Text("CONECTAR AL HARDWARE"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================== DASHBOARD HIDRICO ========================
class DashboardHidrico extends StatefulWidget {
  const DashboardHidrico({super.key});

  @override
  State<DashboardHidrico> createState() => _DashboardHidricoState();
}

class _DashboardHidricoState extends State<DashboardHidrico> {
  final String ipESP32 = "10.245.250.39"; // ← CAMBIA ESTO POR LA IP REAL

  double nivelAgua = 0.0;
  double nivelCm = 0.0;
  double volumenCm3 = 0.0;
  double litros = 0.0;
  double temperatura = 0.0;

  String estadoSistema = "CONECTANDO HARDWARE...";
  String estadoSensor = "BUSCANDO...";
  Timer? _timerHardware;

  Future<void> leerHardware() async {
    if (!mounted) return;

    try {
      final response = await http
          .get(Uri.parse('http://$ipESP32/status'))
          .timeout(const Duration(seconds: 3));

      if (response.statusCode == 200 && mounted) {
        final data = json.decode(response.body);
        setState(() {
          nivelAgua = data['distancia_porcentaje']?.toDouble() ?? 0.0;
          nivelCm = data['nivel_cm']?.toDouble() ?? 0.0;
          volumenCm3 = data['volumen_cm3']?.toDouble() ?? 0.0;
          litros = data['litros']?.toDouble() ?? 0.0;
          temperatura = data['temp']?.toDouble() ?? 21.0;

          estadoSensor = "ACTIVO";
          estadoSistema = nivelAgua <= 0.25 ? "CRÍTICO" : "ÓPTIMO";
        });
      }
    } catch (e) {
      print("Error de conexión: $e");
      if (mounted) {
        setState(() {
          estadoSistema = "FALLA DE CONEXIÓN";
          estadoSensor = "DESCONECTADO";
        });
      }
    }
  }

  void _solicitarPipaLogistica() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          "Conectando con proveedor logístico local... Solicitud en proceso.",
        ),
        backgroundColor: Colors.blueAccent,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      leerHardware();
      _timerHardware = Timer.periodic(
        const Duration(seconds: 3),
        (t) => leerHardware(),
      );
    });
  }

  @override
  void dispose() {
    _timerHardware?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF090B15),
      appBar: AppBar(
        title: const Text(
          "CHICOSNET MONITOR",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
          ),
        ),
        backgroundColor: const Color(0xFF0A0E21),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.cyanAccent),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      ConfiguracionRecipiente(ipESP32: ipESP32),
                ),
              );
            },
          ),
          Row(
            children: [
              const Text(
                "SINCRO",
                style: TextStyle(fontSize: 10, color: Colors.white54),
              ),
              const SizedBox(width: 5),
              Icon(
                Icons.sync,
                size: 16,
                color: estadoSensor == "ACTIVO"
                    ? Colors.cyanAccent
                    : Colors.redAccent,
              ),
              const SizedBox(width: 20),
            ],
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 4,
              child: Column(
                children: [
                  _statusIndicatorCard(
                    "ESTADO DEL SISTEMA",
                    estadoSistema,
                    estadoSistema.contains("ÓPTIMO")
                        ? Colors.greenAccent
                        : Colors.redAccent,
                  ),
                  const SizedBox(height: 15),
                  _statusIndicatorCard(
                    "SENSOR ULTRASONIDO",
                    estadoSensor,
                    estadoSensor == "ACTIVO"
                        ? Colors.greenAccent
                        : Colors.amberAccent,
                  ),
                  const SizedBox(height: 15),
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFF141526),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            "NIVEL DE CISTERNA",
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.white54,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 30),
                          Stack(
                            alignment: Alignment.bottomCenter,
                            children: [
                              Container(
                                width: 90,
                                height: 200,
                                decoration: BoxDecoration(
                                  color: Colors.transparent,
                                  border: Border.all(
                                    color: Colors.white24,
                                    width: 2,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 500),
                                width: 86,
                                height:
                                    196 *
                                    (nivelAgua > 1.0
                                        ? 1.0
                                        : (nivelAgua < 0.0 ? 0.0 : nivelAgua)),
                                decoration: BoxDecoration(
                                  color: Colors.cyanAccent,
                                  borderRadius: BorderRadius.only(
                                    bottomLeft: const Radius.circular(12),
                                    bottomRight: const Radius.circular(12),
                                    topLeft: Radius.circular(
                                      nivelAgua > 0.95 ? 12 : 2,
                                    ),
                                    topRight: Radius.circular(
                                      nivelAgua > 0.95 ? 12 : 2,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 25),
                          Text(
                            "${(nivelAgua * 100).toInt()}%",
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.cyanAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              flex: 6,
              child: Column(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        _metricGridCard(
                          "NIVEL REAL",
                          "${nivelCm.toStringAsFixed(1)} cm",
                          Icons.straighten,
                          Colors.purpleAccent,
                        ),
                        const SizedBox(width: 15),
                        _metricGridCard(
                          "VOLUMEN",
                          "${volumenCm3.toInt()} cm³",
                          Icons.inventory_2_outlined,
                          Colors.orangeAccent,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 15),
                  Expanded(
                    child: Row(
                      children: [
                        _metricGridCard(
                          "LITROS TOTALES",
                          "${litros.toStringAsFixed(2)} L",
                          Icons.water_drop,
                          Colors.blueAccent,
                        ),
                        const SizedBox(width: 15),
                        _metricGridCard(
                          "TEMP. AGUA",
                          "$temperatura°C",
                          Icons.thermostat,
                          Colors.cyanAccent,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 60,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1D2040),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(
                            color: Colors.blueAccent,
                            width: 1.5,
                          ),
                        ),
                      ),
                      onPressed: _solicitarPipaLogistica,
                      icon: const Icon(
                        Icons.local_shipping,
                        color: Colors.blueAccent,
                      ),
                      label: const Text(
                        "SOLICITAR SUMINISTRO EXTERNO",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusIndicatorCard(String title, String value, Color statusColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF141526),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 9,
              color: Colors.white54,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: statusColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricGridCard(
    String title,
    String value,
    IconData icon,
    Color iconColor,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: const Color(0xFF141526),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: iconColor, size: 28),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 9,
                    color: Colors.white54,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ======================== PANTALLA DE CONFIGURACIÓN ========================
class ConfiguracionRecipiente extends StatefulWidget {
  final String ipESP32;
  const ConfiguracionRecipiente({super.key, required this.ipESP32});

  @override
  State<ConfiguracionRecipiente> createState() =>
      _ConfiguracionRecipienteState();
}

class _ConfiguracionRecipienteState extends State<ConfiguracionRecipiente> {
  final _largoController = TextEditingController(text: '10.0');
  final _anchoController = TextEditingController(text: '10.0');
  final _alturaController = TextEditingController(text: '14.0');

  bool _isLoading = false;
  String _mensaje = '';

  @override
  void initState() {
    super.initState();
    _cargarConfiguracionGuardada();
  }

  Future<void> _cargarConfiguracionGuardada() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _largoController.text = prefs.getString('largo') ?? '10.0';
      _anchoController.text = prefs.getString('ancho') ?? '10.0';
      _alturaController.text = prefs.getString('altura') ?? '14.0';
    });
  }

  Future<void> _guardarConfiguracion() async {
    setState(() {
      _isLoading = true;
      _mensaje = '';
    });

    try {
      final uri = Uri.parse('http://${widget.ipESP32}/config');
      final response = await http
          .post(
            uri,
            body: {
              'largo': _largoController.text,
              'ancho': _anchoController.text,
              'altura': _alturaController.text,
            },
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        // Guardar localmente
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('largo', _largoController.text);
        await prefs.setString('ancho', _anchoController.text);
        await prefs.setString('altura', _alturaController.text);

        setState(() {
          _mensaje = '✅ Configuración guardada correctamente';
        });
      } else {
        setState(() {
          _mensaje = '❌ Error: ${response.body}';
        });
      }
    } catch (e) {
      setState(() {
        _mensaje = '❌ Error de conexión: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Configurar Recipiente'),
        backgroundColor: const Color(0xFF0A0E21),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ingresa las dimensiones del recipiente (en cm):',
              style: TextStyle(color: Colors.white70, fontSize: 16),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _largoController,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Largo (cm)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: _anchoController,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Ancho (cm)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: _alturaController,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Altura total del sensor (cm)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 30),
            if (_mensaje.isNotEmpty)
              Text(
                _mensaje,
                style: TextStyle(
                  color: _mensaje.contains('✅') ? Colors.green : Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _guardarConfiguracion,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.cyanAccent.shade700,
                  foregroundColor: Colors.white,
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('GUARDAR CONFIGURACIÓN'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
