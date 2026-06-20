# ICS Elevator Cyber Research Simulation

> **For research and educational purposes only.**

A full Docker-based simulation of an Industrial Control System (ICS) — specifically an elevator shaft PLC controller — across two security scenarios for comparative cyber assessment.

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                   ICS ELEVATOR SIMULATION                        │
│                                                                   │
│  ┌────────────────┐    Modbus TCP    ┌──────────────────────┐   │
│  │  PLC Simulator │◄────────────────►│   HMI Web Interface  │   │
│  │  ELV-7000      │   port 502       │   Flask HTTP :80     │   │
│  │  Elevator      │                  │   admin/admin        │   │
│  │  State Machine │                  └──────────────────────┘   │
│  │                │                           │                   │
│  └───────┬────────┘                    ┌──────▼────────┐        │
│          │                             │  MySQL DB     │        │
│    ┌─────▼──────┐                      │  :3306        │        │
│    │ SNMP Agent │                      │  ICS Configs  │        │
│    │ :161/udp   │                      └───────────────┘        │
│    │ community  │                                                 │
│    │ "public"   │     ┌──────────────────────────────────┐      │
│    └────────────┘     │  Assessment Engine               │      │
│                        │  - Nmap port scanning            │      │
│                        │  - Modbus enumeration            │      │
│                        │  - SNMP enumeration              │      │
│                        │  - HTTP/credential testing       │      │
│                        │  - Vulnerability scoring         │      │
│                        │  ↓ JSON + Excel + HTML Dashboard │      │
│                        └──────────────────────────────────┘      │
└─────────────────────────────────────────────────────────────────┘
```

---

## 🔴 Scenario 1 — Unsecured (No Firewall)

| Service          | Port       | Status   | Notes                          |
|-----------------|------------|----------|--------------------------------|
| Modbus TCP      | 502/tcp    | OPEN     | No authentication, writable    |
| HMI Web         | 8080/tcp   | OPEN     | Default creds admin:admin      |
| MySQL           | 3306/tcp   | OPEN     | ICS database exposed           |
| SNMP            | 161/udp    | OPEN     | Community "public" accepted    |
| Telnet          | 23/tcp     | OPEN     | Cleartext protocol             |
| SSH             | 22/tcp     | OPEN     | No restriction                 |

Expected Assessment Metrics:
- **Risk Score**: ~9.0–10.0 / 10
- **Vulnerabilities**: 7–9 findings
- **Critical**: 2–3 (Modbus write, Default creds)
- **High**: 2–3 (SNMP, MySQL, Telnet)

---

## 🟢 Scenario 2 — Secured (Firewall Protected)

| Service          | Port       | Status    | Notes                          |
|-----------------|------------|-----------|--------------------------------|
| Modbus TCP      | 502/tcp    | BLOCKED   | Firewall DROP                  |
| HMI Web         | 8081/tcp   | OPEN      | Controlled access only         |
| MySQL           | 3306/tcp   | BLOCKED   | Internal only                  |
| SNMP            | 161/udp    | BLOCKED   | Internal network only          |
| Telnet          | 23/tcp     | BLOCKED   | Disabled                       |
| SSH             | 22/tcp     | RESTRICTED| Management VLAN only           |

Expected Assessment Metrics:
- **Risk Score**: ~0–2.0 / 10
- **Vulnerabilities**: 0–2 findings
- **Critical**: 0
- **High**: 0

---

## 🚀 Quick Start

### Prerequisites
- Docker Engine 20.10+
- Docker Compose v2.0+
- At least 4GB RAM

### Run Scenario 1 (Unsecured)
```bash
cd ics-simulation
./run.sh scenario1
```
Access:
- HMI: http://localhost:8080 (admin/admin)
- Dashboard: http://localhost:9090
- Modbus: localhost:502

### Run Scenario 2 (Secured)
```bash
./run.sh scenario2
```
Access:
- HMI: http://localhost:8081
- Dashboard: http://localhost:9091

### Run Both for Comparison
```bash
./run.sh both
```

### Stop All
```bash
./run.sh stop
```

---

## 📊 Reports Generated

Each assessment produces three output formats in `/reports`:

| File                              | Format | Contents                                    |
|-----------------------------------|--------|---------------------------------------------|
| `index_unsecured.html`            | HTML   | Interactive dashboard with charts           |
| `index_secured.html`              | HTML   | Secured scenario dashboard                  |
| `ics_assessment_<scenario>_*.json`| JSON   | Machine-readable full assessment data       |
| `ics_assessment_<scenario>_*.xlsx`| Excel  | Executive summary + vuln table + port scan  |

---

## 🔬 PLC Register Map

The elevator PLC exposes the following Modbus registers:

| Type              | Address | Name              | Description               |
|-------------------|---------|-------------------|---------------------------|
| Coil              | 0       | Motor UP          | Enable upward motor drive |
| Coil              | 1       | Motor DOWN        | Enable downward drive     |
| Coil              | 2       | Door OPEN         | Open door command         |
| Coil              | 4       | Emergency STOP    | Engage E-Stop             |
| Holding Register  | 0       | Target Floor      | Set destination (1-5)     |
| Input Register    | 0       | Current Floor     | Live floor position       |
| Input Register    | 1       | Motor Speed       | 0-100%                    |
| Input Register    | 2       | Load Weight       | kg                        |

---

## ⚠️ Disclaimer

This simulation is designed **strictly for cybersecurity research and education**. 
All vulnerabilities are intentionally introduced for comparison purposes. 
Do not deploy in production. Do not use techniques demonstrated here against real systems.

