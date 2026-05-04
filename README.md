<div align="center">

# 🧠 ClubMind
### *Seniors Graduate. Knowledge Shouldn't.*

**AI-Powered Institutional Memory for College Clubs**

[![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![Supabase](https://img.shields.io/badge/Supabase-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white)](https://supabase.com)
[![Claude](https://img.shields.io/badge/Claude_AI-D97757?style=for-the-badge&logo=anthropic&logoColor=white)](https://anthropic.com)

**No knowledge is ever lost again.**

</div>

---

## 🚨 The Problem

Every year, student clubs lose **everything** when seniors graduate.

```
❌ Vendor contacts → Gone
❌ Sponsorship leads → Gone
❌ Event formats that worked → Gone
❌ Lessons learned the hard way → Gone
❌ Decisions made and why → Gone
```

**The next batch starts from zero. Repeats the same mistakes. Every. Single. Year.**

---

## 💡 The Solution — ClubMind

ClubMind is an **AI-powered mobile app** that captures, preserves, and transfers a club's institutional knowledge across graduating batches.

Members log knowledge in plain language → AI organizes it automatically → New batches query everything instantly in plain English.

> *"Knowledge that compounds. Every batch leaves a stronger foundation for the next."*

---

## ✨ Features

| Feature | Description |
|---------|-------------|
| 📝 **Knowledge Logger** | Log entries in plain text. AI auto-tags by category: Vendor, Sponsor, Decision, Lesson Learned |
| 🤖 **AI Query System** | Ask in plain English — "Who handled sound equipment last year?" — get instant answers |
| 📊 **Club Health Dashboard** | Visual knowledge score showing what's documented and what's missing |
| 📅 **Year-wise Analysis** | Browse and filter knowledge by batch and year |
| 📄 **Handover Report Generator** | One-click PDF export with all contacts, decisions, and lessons for next batch |
| 🔐 **Secure Authentication** | Supabase-powered auth with role-based access |

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────────┐
│           Flutter Mobile App                 │
│   (Logger + Query + Dashboard + Reports)     │
└──────────────┬──────────────────────────────┘
               │
┌──────────────▼──────────────────────────────┐
│              Supabase Backend                │
│     (Database + Auth + Real-time)            │
└──────────────┬──────────────────────────────┘
               │
       ┌───────┴────────┐
       │                │
┌──────▼──────┐  ┌──────▼──────────────────┐
│  Grok API   │  │      Claude API          │
│ AI Queries  │  │  Report Generation       │
│ Auto-tagging│  │  Knowledge Summarization │
└─────────────┘  └──────────────────────────┘
```

---

## 🛠️ Tech Stack

```
Frontend        →  Flutter + Dart
Backend         →  Supabase (Database + Auth + Storage)
AI Query Engine →  Grok API (natural language queries)
Report Engine   →  Claude API (report generation + summaries)
PDF Export      →  Flutter PDF package
Database        →  PostgreSQL (via Supabase)
```

---

## 🚀 Quick Start

### Prerequisites
```
Flutter SDK >= 3.0.0
Dart >= 3.0.0
Supabase account
Grok API key
Claude API key
```

### Installation

```bash
# Clone the repository
git clone https://github.com/SuhasHanamannavar/clubmind.git

# Navigate to project directory
cd clubmind

# Install dependencies
flutter pub get

# Run the app
flutter run
```

### Environment Setup

Create a `.env` file in root directory:

```env
SUPABASE_URL=your_supabase_url
SUPABASE_ANON_KEY=your_supabase_anon_key
GROK_API_KEY=your_grok_api_key
CLAUDE_API_KEY=your_claude_api_key
```

---

## 📁 Project Structure

```
lib/
├── main.dart                    ← App entry point
├── screens/
│   ├── dashboard/               ← Club health dashboard
│   ├── logger/                  ← Knowledge logger
│   ├── query/                   ← AI query interface
│   ├── reports/                 ← Handover report generator
│   └── analysis/                ← Year-wise analysis
├── services/
│   ├── supabase_service.dart    ← Database operations
│   ├── grok_service.dart        ← AI query engine
│   └── report_service.dart      ← PDF generation
├── models/                      ← Data models
└── widgets/                     ← Reusable UI components
```

---

## 🗄️ Database Schema

```sql
-- Knowledge entries table
knowledge_entries (
  id, club_id, batch_year,
  category,     -- vendor/sponsor/decision/lesson
  content,      -- the actual knowledge
  tags,         -- AI auto-generated tags
  created_by, created_at
)

-- Clubs table
clubs (
  id, name, college,
  current_batch, health_score
)

-- Members table
members (
  id, club_id, name,
  role, batch_year
)
```

---

## 🤖 How AI Works in ClubMind

### Auto-Tagging (Grok API)
```
Member types: "We used Sharma Sounds for the fest,
               they charged 15k and were reliable"

AI detects  : Category = Vendor
              Tags = [sound, equipment, fest, reliable]
              Stores with full context automatically
```

### Natural Language Query (Grok API)
```
Query  : "Who handled sound equipment last year?"

AI searches entire knowledge base
Returns: "In 2024-25, Sharma Sounds was used.
          Contact: 9876543210. Cost: ₹15,000.
          Logged by: Rahul (Events Head)"
```

### Report Generation (Claude API)
```
One click → Claude reads all entries
          → Generates structured PDF report
          → Complete handover document
          → Ready for next batch in seconds
```

---

## 📊 Club Health Score

ClubMind tracks what knowledge exists and what's missing:

```
Vendors documented      ████████░░  80%
Sponsors documented     ██████░░░░  60%
Decisions logged        █████████░  90%
Lessons recorded        ███████░░░  70%

Overall Health Score: 75% 🟡
```

---

## 💼 Why ClubMind?

Student clubs are the backbone of college communities. They run fests, drive innovation, and build leadership.

**But every year when seniors graduate, years of collective knowledge walks out with them.**

ClubMind ensures that knowledge **compounds** — every batch leaves a stronger foundation for the next.

Over time, a club powered by ClubMind becomes:
- ✅ Better funded (sponsor relationships preserved)
- ✅ Better organized (vendor contacts maintained)
- ✅ More impactful (lessons learned, not repeated)

---

## 🗺️ Roadmap

- [x] Knowledge Logger with AI auto-tagging
- [x] AI Query System (plain English)
- [x] Club Health Dashboard
- [x] Year-wise Analysis
- [x] Handover Report Generator
- [ ] Multi-club support
- [ ] Inter-college knowledge sharing
- [ ] WhatsApp/Slack integration
- [ ] Voice logging

---

## 👨‍💻 Built By

**Suhas Hanamannavar**
1st Year ECE | Cambridge Institute of Technology, Bangalore

[![GitHub](https://img.shields.io/badge/GitHub-100000?style=for-the-badge&logo=github&logoColor=white)](https://github.com/SuhasHanamannavar)

---

## 📄 License

MIT License — feel free to use, modify, and build on this.

---

<div align="center">

**If this project helped you, give it a ⭐**

*Seniors graduate. Knowledge shouldn't.* 🧠

</div>
