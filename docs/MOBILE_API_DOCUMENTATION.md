# Serv5 Hub — Mobile API Documentation
> **Base URL:** `https://hub.serv5group.com/api/v1`  
> **Headers:**
> - `Authorization: Bearer {token}`
> - `Accept: application/json`
> - `Content-Type: application/json`
> - `Accept-Language: ar` (أو `en` للغة الإنجليزية)

---

## 1. حسابات الدخول المعتمدة للاختبار (Approved Test Accounts)

| الاسم | البريد الإلكتروني | كلمة المرور | الدور الوظيفي |
| :--- | :--- | :--- | :--- |
| **System Admin (Placeholder)** | `admin@example.com` | `<REDACTED_IN_REPO>` | Super Admin / HR |
| **Employee 1 (Placeholder)** | `employee1@example.com` | `<REDACTED_IN_REPO>` | Employee |
| **HR Admin (Placeholder)** | `hr.admin@example.com` | `<REDACTED_IN_REPO>` | HR / Admin |

### تسجيل الدخول:
`POST /auth/login` 
```json
{
  "email": "employee1@example.com",
  "password": "<REDACTED_IN_REPO>"
}
```

---

## 2. شاشة الرئيسية وتسجيل الحضور (Check-In & Home Screen)

### إحداثيات مقر الشركة المعتمد (المنصورة):
- **Latitude:** `31.0537236`
- **Longitude:** `31.4091538`
- **نصف القطر المسموح:** `300` متر.

---

### أ) تسجيل الحضور (Check-In)
- **Endpoint:** `POST /attendance/check-in`
- **Payload:**
```json
{
  "latitude": 31.0537236,
  "longitude": 31.4091538
}
```

### ب) جلب حالة حضور اليوم (Today's Status)
- **Endpoint:** `GET /attendance/today`

---

### استجابة السيرفر لشاشة الحضور (تطابق التصميم 100%):
```json
{
  "success": true,
  "message": "تم تسجيل الحضور بنجاح.",
  "data": {
    "id": 16,
    "date": "2026-11-16",
    "check_in": "09:07 AM",
    "check_out": "--:--",
    "status": "in_progress",
    "status_label": "قيد التنفيذ",
    "status_color": "#3B82F6",
    "status_bg": "#DBEAFE",

    "attendance_details": {
      "schedule": "Flexible hours",
      "schedule_en": "Flexible hours",
      "schedule_ar": "ساعات عمل مرنة",
      "actual_check_in": "09:07 AM",
      "actual_check_out": "After Check Out",
      "actual_check_out_ar": "بعد تسجيل الانصراف",
      "attendance_status": "in_progress",
      "attendance_status_label": "In progress",
      "attendance_status_label_ar": "قيد التنفيذ",
      "attendance_status_color": "#3B82F6",
      "attendance_status_bg": "#DBEAFE"
    },

    "working_card": {
      "is_working_now": true,
      "working_status_label": "Working now",
      "branch_info": "Checked in at Serv5 Mansoura HQ",
      "branch_info_en": "Checked in at Serv5 Mansoura HQ",
      "branch_info_ar": "تم تسجيل الحضور في Serv5 Mansoura HQ",
      "timer_start": "2026-11-16T09:07:00Z",
      "elapsed_seconds": 13338,
      "formatted_elapsed": "03:42:18",
      "can_check_out": true,
      "current_step": 2,
      "stepper": [
        {"step": 1, "name": "Check in", "name_ar": "تسجيل الحضور", "completed": true},
        {"step": 2, "name": "Work", "name_ar": "العمل", "completed": false, "active": true},
        {"step": 3, "name": "Check out", "name_ar": "تسجيل الانصراف", "completed": false}
      ]
    },

    "header": {
      "formatted_date": "Tuesday, 14 May 2024",
      "formatted_date_ar": "الثلاثاء، 14 مايو 2024",
      "greeting": "Good morning, Omar",
      "greeting_ar": "صباح الخير، عمر",
      "avatar_initials": "OM",
      "employee_name": "Omar"
    }
  }
}
```

---

### جـ) تسجيل الانصراف (Check-Out)
- **Endpoint:** `POST /attendance/check-out`
- **Payload:**
```json
{
  "latitude": 31.0537236,
  "longitude": 31.4091538
}
```

---

## 3. شاشة سجل الحضور والغياب (Attendance History — Previous Days)

تعرض هذه الشاشة قائمة الأيام السابقة (الأحدث أولاً) وتوضح تفاصيل حضور الموظف، غيابه، استئذانه، إجازاته، والعطلات الأسبوعية.

- **Endpoint:** `GET /attendance/history`

### خيارات الفلترة المتاحة (Query Parameters):
1. **فلترة بالشهر (Month Selector):**
   - `?month=2026-11` أو `?month=11&year=2026`
2. **فلترة بمجال تواريخ (Date Range):**
   - `?from_date=2026-11-01&to_date=2026-11-30` (أو `?from=...&to=...`)
3. **فلترة بيوم محدد (Single Date):**
   - `?date=2026-11-11`
4. **فلترة بحالة معينة (Status Filter):**
   - `?status=all` (الكل)
   - `?status=present` (الحاضر فقط)
   - `?status=absent` (الغياب فقط)
   - `?status=permission` (الاستئذان فقط)
   - `?status=leave` (الإجازات فقط)
   - `?status=weekend` (العطلات فقط)

---

### استجابة السيرفر لقائمة الأيام السابقة (HTTP 200 OK):
```json
{
  "success": true,
  "message": "Data retrieved successfully.",
  "data": {
    "header": {
      "title": "Details",
      "active_tab": "history",
      "section_title": "Previous days",
      "selected_month": "November 2026",
      "selected_month_en": "November 2026",
      "selected_month_ar": "نوفمبر 2026",
      "selected_month_key": "2026-11"
    },
    "available_months": [
      {"key": "2026-11", "label": "November 2026", "label_ar": "نوفمبر 2026"},
      {"key": "2026-10", "label": "October 2026", "label_ar": "أكتوبر 2026"},
      {"key": "2026-09", "label": "September 2026", "label_ar": "سبتمبر 2026"}
    ],
    "previous_days": [
      {
        "date": "2026-11-16",
        "day_date_label": "Monday, 16 Nov",
        "day_date_label_ar": "الإثنين، 16 نوفمبر",
        "time_range": "02:43 PM - In progress",
        "duration_label": "0h 03m",
        "status": "in_progress",
        "status_label": "In progress",
        "status_label_ar": "قيد التنفيذ",
        "status_color": "#3B82F6",
        "status_bg": "#DBEAFE",
        "is_off": false,
        "check_in": "02:43 PM",
        "check_out": null
      },
      {
        "date": "2026-11-15",
        "day_date_label": "Sunday, 15 Nov",
        "day_date_label_ar": "الأحد، 15 نوفمبر",
        "time_range": "Weekend",
        "duration_label": "—",
        "status": "weekend",
        "status_label": "Off",
        "status_label_ar": "عطلة",
        "status_color": "#9CA3AF",
        "status_bg": "#F3F4F6",
        "is_off": true,
        "check_in": null,
        "check_out": null
      },
      {
        "date": "2026-11-12",
        "day_date_label": "Thursday, 12 Nov",
        "day_date_label_ar": "الخميس، 12 نوفمبر",
        "time_range": "Absent",
        "duration_label": "—",
        "status": "absent",
        "status_label": "Absent",
        "status_label_ar": "غائب",
        "status_color": "#EF4444",
        "status_bg": "#FEE2E2",
        "is_off": false,
        "check_in": null,
        "check_out": null
      },
      {
        "date": "2026-11-11",
        "day_date_label": "Wednesday, 11 Nov",
        "day_date_label_ar": "الأربعاء، 11 نوفمبر",
        "time_range": "08:58 AM - 05:02 PM",
        "duration_label": "8h 04m",
        "status": "present",
        "status_label": "Present",
        "status_label_ar": "حاضر",
        "status_color": "#10B981",
        "status_bg": "#D1FAE5",
        "is_off": false,
        "check_in": "08:58 AM",
        "check_out": "05:02 PM",
        "work_minutes": 484,
        "work_hours": 8.07
      },
      {
        "date": "2026-11-09",
        "day_date_label": "Monday, 09 Nov",
        "day_date_label_ar": "الإثنين، 09 نوفمبر",
        "time_range": "10:00 AM - 12:00 PM",
        "duration_label": "2h 00m",
        "status": "permission",
        "status_label": "Permission",
        "status_label_ar": "استئذان",
        "status_color": "#3B82F6",
        "status_bg": "#DBEAFE",
        "is_off": false,
        "check_in": null,
        "check_out": null
      },
      {
        "date": "2026-11-05",
        "day_date_label": "Thursday, 05 Nov",
        "day_date_label_ar": "الخميس، 05 نوفمبر",
        "time_range": "Annual Leave",
        "duration_label": "—",
        "status": "leave",
        "status_label": "Leave",
        "status_label_ar": "إجازة",
        "status_color": "#6366F1",
        "status_bg": "#EEF2FF",
        "is_off": true,
        "leave_type": "Annual Leave"
      }
    ],
    "statistics": {
      "total_days": 16,
      "present_days": 3,
      "late_days": 1,
      "absent_days": 4,
      "permission_days": 1,
      "leave_days": 1,
      "weekend_days": 7,
      "total_delay_minutes": 5,
      "total_work_minutes": 972,
      "total_work_hours": 16.2
    }
  }
}
```

---

## 4. شاشة الطلبات وأرصدة الإجازات (Requests & Balances)
- **Endpoint:** `GET /leaves`
- يُرجع بطاقة الرصيد العلوية `meta.balance_card` مع شريط التقدم:
  - `available_days` (14), `used_days` (6), `total_allowance` (20), `progress` (0.3).
  - الفلاتر: التابات (`all`, `pending`, `approved`, `rejected`).
  - قائمة الطلبات بتنسيق السطر المنسق: `20 - 22 May · 3 days · Submitted 12 May`.

---

## 5. شاشة طلب إجازة جديد (New Request — Leave)
- **Endpoint:** `POST /leaves`
```json
{
  "leave_type_id": 1,
  "start_date": "2026-06-01",
  "end_date": "2026-06-03",
  "reason": "ظرف عائلي طارئ"
}
```

---

## 6. شاشة طلب استئذان جديد (New Request — Permission)
- **Endpoint:** `POST /leaves`
```json
{
  "date": "2026-05-25",
  "requested_time": "11:30",
  "duration": 2,
  "reason": "استئذان لموعد عيادة الأسنان"
}
```
> يتعرف السيرفر تلقائياً على طلب الاستئذان ويحسب وقت النهاية (`end_time = 13:30`) والخصم الساعي بدقة.
