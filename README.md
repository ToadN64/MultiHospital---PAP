# Dr. Amigo (MultiHospital)

Aplicação multiplataforma de gestão clínica e acompanhamento de saúde desenvolvida em **Flutter** e **Firebase**, originalmente criada como Prova de Aptidão Profissional (PAP - 2024) e posteriormente reforçada com boas práticas de **cibersegurança**.

A plataforma liga **Pacientes**, **Profissionais de Saúde**, **Estabelecimentos de Saúde** e **Administradores**, centralizando o agendamento de consultas, o acesso a documentos clínicos e a localização de serviços de saúde próximos.

---

## Funcionalidades Principais

### Paciente
* **Agenda e Consultas:** Visualização de próximas marcações em calendário interativo (`TableCalendar`) com detalhes do médico e estabelecimento.
* **Mapa de Serviços Próximos:** Localização de hospitais e farmácias nas proximidades com Google Maps/Places e chamada rápida (unidade selecionada ou linha SNS 24).
* **Associações e Notificações:** Aceitação ou recusa de pedidos de associação enviados por médicos e receção de notificações em tempo real.
* **Gestão de Perfil:** Atualização de dados pessoais e fotografia de perfil.

### Profissional de Saúde (Médico)
* **Gestão de Pacientes:** Envio de pedidos de associação e gestão da lista de pacientes associados.
* **Marcação de Consultas:** Criação e edição de consultas associadas às especialidades do médico e aos estabelecimentos onde exerce.
* **Emissão Documental:** Upload e gestão de exames, receitas e declarações para os seus pacientes.

### Estabelecimento de Saúde (Hospital / Clínica / Centro de Saúde)
* **Corpo Clínico:** Pesquisa e associação de profissionais de saúde ao estabelecimento.
* **Agenda Institucional:** Acompanhamento das consultas marcadas nas suas instalações.
* **Faturação e Documentos:** Emissão de recibos e declarações para os utentes.

### Administração (Web)
* Gestão de profissionais de saúde, estabelecimentos, especialidades e tipos de consultas, com ativação/desativação de contas e reautenticação de administrador para operações sensíveis.

---

## Stack Tecnológica

* **Frontend:** Flutter / Dart (Android, iOS e Web), Riverpod
* **Backend & Cloud:** Firebase Authentication, Cloud Firestore, Firebase Storage, Firebase Cloud Messaging, Firebase Cloud Functions (TypeScript)
* **Mapas e Proxy Web:** Google Maps SDK, Google Places API e servidor proxy em Node.js / Express (`proxy-server.js`)

---

## Medidas de Cibersegurança

* **Controlo de Acessos (RBAC/ABAC):** Regras restritivas no Cloud Firestore (`firestore.rules`) e Firebase Storage (`storage.rules`) com negação por omissão, garantindo isolamento de dados clínicos por utente e emissor.
* **Proteção de Credenciais:** Variáveis sensíveis carregadas fora do repositório (`.env`, `web/maps-config.js`, `--dart-define-from-file=.env`), sem chaves privadas ou segredos *hardcoded*.
* **Proxy Seguro contra SSRF:** O servidor `proxy-server.js` expõe apenas endpoints dedicados e validados para a Google Places API, com restrição de origens CORS e injeção da chave no lado do servidor.
* **Autenticação Reforçada:** Política de palavra-passe forte, validação de NIF português, proteção contra enumeração de contas e reautenticação por palavra-passe para ações administrativas.
* **Validação de Ficheiros e URLs:** Limites de tamanho, validação de MIME types no Storage, sanitização de nomes de ficheiros contra *Path Traversal* e abertura restrita a URLs `https://`.
* **Cloud Functions Autenticadas:** Verificação de sessão, perfil autorizado e validação de parâmetros em `functions/src/index.ts`.
* **Hardening Mobile:** `FirebaseMessagingService` não exportado, `allowBackup="false"` e `FileProvider` restrito a diretórios da aplicação no Android.

---

## Como Executar Localmente

### Pré-requisitos
* Flutter SDK (`>= 3.2.5`)
* Node.js (`>= 18`)
* Projeto Firebase configurado (Authentication, Firestore, Storage)

### 1. Configurar variáveis de ambiente
Copie os ficheiros de exemplo e preencha com as suas chaves (ambos os ficheiros finais estão ignorados no `.gitignore`):

```bash
cp .env.example .env
cp web/maps-config.example.js web/maps-config.js
```

### 2. Instalar dependências
```bash
flutter pub get
npm install
npm --prefix functions install
```

### 3. Iniciar o proxy de mapas (necessário para pesquisa de locais na Web)
```bash
node proxy-server.js
```

### 4. Executar a aplicação Flutter
```bash
flutter run --dart-define-from-file=.env
```

### 5. Publicar regras de segurança no Firebase
```bash
firebase deploy --only firestore:rules,storage
```

---

## Autor

Desenvolvido por **Henrique Azevedo** — Projeto PAP (2024).
