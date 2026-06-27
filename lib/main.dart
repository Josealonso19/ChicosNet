import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

void main() {
  runApp(const ChicosNetApp());
}

class ChicosNetApp extends StatelessWidget {
  const ChicosNetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'CHICOSNET MONITOR',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF090B15),
      ),
      home: const LoginPage(),
    );
  }
}

// =====================================================
// LOGIN
// =====================================================

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController userController = TextEditingController();

  final TextEditingController passController = TextEditingController();

  void login() {
    if (userController.text == "admin" && passController.text == "1234") {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const DashboardHidrico()),
      );
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Acceso denegado")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(30),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.water_drop, size: 90, color: Colors.cyanAccent),

              const SizedBox(height: 25),

              const Text(
                "CHICOSNET MONITOR",
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),

              const SizedBox(height: 40),

              TextField(
                controller: userController,
                decoration: InputDecoration(
                  labelText: "Usuario",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              TextField(
                controller: passController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: "Contraseña",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),

              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: login,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.cyanAccent.shade700,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    "CONECTAR AL HARDWARE",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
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

// =====================================================
// DASHBOARD
// =====================================================

class DashboardHidrico extends StatefulWidget {
  const DashboardHidrico({super.key});

  @override
  State<DashboardHidrico> createState() => _DashboardHidricoState();
}

class _DashboardHidricoState extends State<DashboardHidrico> {
  // =========================================
  // IP DEL ESP32
  // =========================================

  final String ipESP32 = "10.199.112.183";

  // =========================================
  // VARIABLES
  // =========================================

  double porcentaje = 0.0;
  double nivelCm = 0.0;
  double volumenCm3 = 0.0;
  double litros = 0.0;
  double temperatura = 0.0;

  bool conectado = false;

  String estadoSistema = "CONECTANDO...";
  String estadoSensor = "BUSCANDO...";
  String ultimaActualizacion = "--:--";

  Timer? timer;

  // =========================================
  // LEER ESP32
  // =========================================

  Future<void> leerESP32() async {
    try {
      final response = await http
          .get(Uri.parse("http://$ipESP32/status"))
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        setState(() {
          conectado = true;

          porcentaje = (data["distancia_porcentaje"] ?? 0).toDouble();

          nivelCm = (data["nivel_cm"] ?? 0).toDouble();

          volumenCm3 = (data["volumen_cm3"] ?? 0).toDouble();

          litros = (data["litros"] ?? 0).toDouble();

          temperatura = (data["temp"] ?? 21).toDouble();

          estadoSensor = "ACTIVO";

          if (porcentaje <= 0.25) {
            estadoSistema = "CRÍTICO";
          } else if (porcentaje <= 0.60) {
            estadoSistema = "MEDIO";
          } else {
            estadoSistema = "ÓPTIMO";
          }

          ultimaActualizacion = TimeOfDay.now().format(context);
        });
      }
    } catch (e) {
      setState(() {
        conectado = false;

        estadoSistema = "DESCONECTADO";
        estadoSensor = "SIN RESPUESTA";
      });

      print(e);
    }
  }

  // =========================================
  // INIT
  // =========================================

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      leerESP32();

      timer = Timer.periodic(const Duration(seconds: 2), (_) {
        leerESP32();
      });
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  // =========================================
  // BOTON
  // =========================================

  void solicitarSuministro() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: Colors.blueAccent,
        content: Text("Solicitud enviada correctamente"),
      ),
    );
  }

  // =========================================
  // UI
  // =========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF090B15),

      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0E21),
        elevation: 0,
        title: const Text(
          "CHICOSNET MONITOR",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
          ),
        ),
        actions: [
          Row(
            children: [
              const Text(
                "SINCRO",
                style: TextStyle(fontSize: 10, color: Colors.white54),
              ),

              const SizedBox(width: 5),

              Icon(
                Icons.sync,
                color: conectado ? Colors.cyanAccent : Colors.redAccent,
              ),

              const SizedBox(width: 20),
            ],
          ),
        ],
      ),

      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            // ==================================
            // PANEL IZQUIERDO
            // ==================================
            Expanded(
              flex: 4,
              child: Column(
                children: [
                  statusCard(
                    "ESTADO DEL SISTEMA",
                    estadoSistema,
                    estadoSistema == "ÓPTIMO"
                        ? Colors.greenAccent
                        : estadoSistema == "CRÍTICO"
                        ? Colors.redAccent
                        : Colors.orangeAccent,
                  ),

                  const SizedBox(height: 15),

                  statusCard(
                    "SENSOR ULTRASONIDO",
                    estadoSensor,
                    conectado ? Colors.cyanAccent : Colors.redAccent,
                  ),

                  const SizedBox(height: 15),

                  Expanded(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF141526),
                        borderRadius: BorderRadius.circular(18),
                      ),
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
                                width: 100,
                                height: 220,
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: Colors.white24,
                                    width: 2,
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),

                              AnimatedContainer(
                                duration: const Duration(milliseconds: 600),
                                width: 96,
                                height: 216 * porcentaje.clamp(0.0, 1.0),
                                decoration: BoxDecoration(
                                  color: Colors.cyanAccent,
                                  borderRadius: BorderRadius.only(
                                    bottomLeft: const Radius.circular(14),
                                    bottomRight: const Radius.circular(14),
                                    topLeft: Radius.circular(
                                      porcentaje > 0.95 ? 14 : 3,
                                    ),
                                    topRight: Radius.circular(
                                      porcentaje > 0.95 ? 14 : 3,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 25),

                          Text(
                            "${(porcentaje * 100).toInt()}%",
                            style: const TextStyle(
                              fontSize: 34,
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

            // ==================================
            // PANEL DERECHO
            // ==================================
            Expanded(
              flex: 6,
              child: Column(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        metricCard(
                          "NIVEL REAL",
                          "${nivelCm.toStringAsFixed(1)} cm",
                          Icons.straighten,
                          Colors.purpleAccent,
                        ),

                        const SizedBox(width: 15),

                        metricCard(
                          "VOLUMEN",
                          "${volumenCm3.toStringAsFixed(0)} cm³",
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
                        metricCard(
                          "LITROS",
                          "${litros.toStringAsFixed(2)} L",
                          Icons.water_drop,
                          Colors.blueAccent,
                        ),

                        const SizedBox(width: 15),

                        metricCard(
                          "TEMP. AGUA",
                          "${temperatura.toStringAsFixed(1)} °C",
                          Icons.thermostat,
                          Colors.cyanAccent,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF141526),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      "Última actualización: $ultimaActualizacion",
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    height: 60,
                    child: ElevatedButton.icon(
                      onPressed: solicitarSuministro,
                      icon: const Icon(
                        Icons.local_shipping,
                        color: Colors.blueAccent,
                      ),
                      label: const Text(
                        "SOLICITAR SUMINISTRO EXTERNO",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1D2040),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: Colors.blueAccent),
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

  // =========================================
  // STATUS CARD
  // =========================================

  Widget statusCard(String title, String value, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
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
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================
  // METRIC CARD
  // =========================================

  Widget metricCard(String title, String value, IconData icon, Color color) {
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
            Icon(icon, color: color, size: 30),

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Colors.white54,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 26,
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
