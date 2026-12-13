# wiresalchifi (`salchifi`)

Analizador de paquetes de red en tiempo real escrito desde cero en **C** sobre **`libpcap`**.

`wiresalchifi` captura las tramas que pasan por una interfaz de red, desencapsula sus cabeceras capa por capa mediante aritmética de punteros (validando siempre la longitud disponible) y traduce los bytes binarios a información legible directamente en la terminal.

> **Estado:** en desarrollo. La sección [Uso](#uso) describe el comportamiento objetivo, y algunas funciones todavía no están implementadas.

---

## Arquitectura y funcionamiento

Cuando los datos viajan por una red, cada capa del modelo TCP/IP agrega su propia cabecera alrededor de la carga útil. `salchifi` realiza el proceso inverso (**desencapsulamiento**) sobre el bloque continuo de bytes que entrega `libpcap`:

```text
[ Ethernet 14 B (+4 por VLAN) ] -> [ IPv4 20–60 B | IPv6 40 B+ ] -> [ TCP 20–60 B | UDP 8 B ] -> [ Payload ]
```

Los tamaños de IPv4 y TCP son **variables**: se calculan a partir de los campos `IHL × 4` y `Data Offset × 4` de cada cabecera, nunca se asumen fijos.

1. **Captura y filtrado en el kernel:** Abre la interfaz con `libpcap` (opcionalmente en modo promiscuo) y compila filtros BPF (_Berkeley Packet Filter_) que el kernel aplica antes de copiar los paquetes a espacio de usuario.
2. **Detección del tipo de enlace:** Consulta `pcap_datalink()` para saber qué cabecera de capa 2 esperar (Ethernet `DLT_EN10MB` o Linux "cooked" `DLT_LINUX_SLL` para la interfaz `any`).
3. **Validación de límites:** Antes de interpretar cada cabecera comprueba que `caplen` (los bytes realmente capturados) alcance para leerla. Los paquetes truncados o malformados se descartan sin leer fuera del búfer.
4. **Mapeo de memoria (_Zero-Copy Casting_):** Superpone las estructuras de los encabezados del sistema (`struct ether_header`, `struct iphdr`, `struct ip6_hdr`, `struct tcphdr`, `struct udphdr`) sobre el puntero de bytes recibido.
5. **Normalización de orden de bytes:** Convierte los campos multibyte de _Network Byte Order_ (big-endian) al orden del host (little-endian en x86 y en la mayoría de los ARM) mediante `ntohs()` y `ntohl()`.
6. **Inspección de tráfico:** Muestra direcciones MAC, direcciones IPv4/IPv6, protocolos de transporte, puertos, banderas de control TCP y un volcado hex/ASCII del _payload_.

---

## Requisitos

- Sistema operativo **Linux** (usa las cabeceras de red de glibc: `<netinet/ip.h>`, `<netinet/tcp.h>`, etc.).
- Compilador **GCC** o **Clang** y **make**.
- Biblioteca de desarrollo **`libpcap`**.

### Instalación de dependencias

- **Arch Linux:**

  ```bash
  sudo pacman -S base-devel libpcap
  ```

- **Debian / Ubuntu:**

  ```bash
  sudo apt update && sudo apt install build-essential libpcap-dev
  ```

---

## Compilación

```bash
git clone https://github.com/EAldana-Dev/WireSalchi-fi.git
cd wiresalchifi
make            # binario optimizado: ./salchifi
make debug      # con -g y -fsanitize=address,undefined para desarrollo
```

Compilación manual, sin `make`:

```bash
gcc -Wall -Wextra -O2 src/*.c -o salchifi -lpcap
```

---

## Uso

```text
./salchifi                              # lista las interfaces disponibles
./salchifi <interfaz> [filtro BPF]      # captura en vivo
./salchifi -r <archivo.pcap> [filtro]   # lee una captura guardada
```

### Permisos

La captura en vivo requiere privilegios. En lugar de usar `sudo` cada vez, puedes asignar las capacidades al binario:

```bash
sudo setcap cap_net_raw,cap_net_admin=eip ./salchifi
```

`CAP_NET_RAW` permite abrir el socket de captura y `CAP_NET_ADMIN` permite activar el modo promiscuo. Listar interfaces y leer archivos `.pcap` no requiere privilegios.

### Listar interfaces disponibles

```bash
./salchifi
```

### Capturar tráfico en una interfaz específica

```bash
sudo ./salchifi eth0
```

### Aplicar filtros BPF

```bash
# Únicamente tráfico DNS (puerto 53)
sudo ./salchifi wlan0 "udp port 53"

# Paquetes ICMP (ping)
sudo ./salchifi eth0 "icmp"

# Tráfico HTTPS (puerto 443, en cualquier dirección)
sudo ./salchifi wlan0 "tcp port 443"
```

### Analizar una captura guardada

```bash
./salchifi -r ejemplos/http.pcap "tcp"
```

Presiona `Ctrl + C` en cualquier momento para detener la captura. `salchifi` sale del bucle de forma ordenada, muestra estadísticas (paquetes recibidos y descartados) y libera los recursos.

### Nota sobre Wi-Fi

En una interfaz inalámbrica en modo normal (_managed_), Linux entrega las tramas con formato Ethernet, pero el modo promiscuo tiene poco efecto: solo verás el tráfico de tu propio equipo y el de _broadcast_/_multicast_. Para observar tramas 802.11 de otros dispositivos se necesita modo monitor, que `salchifi` todavía no soporta.

---

## Uso responsable

Captura tráfico únicamente en redes y equipos propios o en los que tengas autorización explícita. Interceptar comunicaciones ajenas puede ser ilegal.

---

## Licencia

Distribuido bajo la licencia **MIT** (ver `LICENSE`). Proyecto educativo para el estudio de redes a bajo nivel y análisis de protocolos.
