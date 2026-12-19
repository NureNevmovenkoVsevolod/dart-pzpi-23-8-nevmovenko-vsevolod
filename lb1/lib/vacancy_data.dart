/// Вхідні дані реєстру вакансій.
library;

/// Рядки реєстру: компанія; посада; стек; рівень; вилка в USD; дата; контакт.
///
/// Рядки 4, 9, 13 і 17 навмисно пошкоджено, а в рядку 11 порушено
/// межі зарплатної вилки.
const rawVacancies = <String>[
  'Orion Soft;Flutter Developer;Dart,Flutter,Firebase;Middle;2200-3200;2026-12-18;olena.koval@orion.example',
  'Kyiv Data Lab;Data Engineer;Python,Airflow,SQL;Senior;4000-5500;2026-12-02;hr@datalab.example',
  'Lviv Games;Unity Developer;C#,Unity;Junior;800-1300;2026-11-20;jobs@lvivgames.example',
  'Orion Soft;QA Engineer;Dart,Selenium;Middle;2026-12-10;olena.koval@orion.example',
  'FinTrack;Backend Developer;Dart,PostgreSQL,Docker;Senior;3800-5000;2026-12-21;career@fintrack.example',
  'FinTrack;Frontend Developer;TypeScript,React;Middle;2000-3000;2026-10-14;career@fintrack.example',
  'MedLink;Java Developer;Java,Spring,SQL;Middle;2400-3400;2026-11-28;anna.bondar@medlink.example',
  'MedLink;DevOps Engineer;Docker,Kubernetes,AWS;Senior;4200-6000;2026-09-30;anna.bondar@medlink.example',
  'Kharkiv Tech;Python Developer;Python,Django,SQL;Middle;від 2000;2026-12-05;job@kharkivtech.example',
  'Kharkiv Tech;Python Developer;Python,Django;Junior;900-1400;2026-12-12;job@kharkivtech.example',
  'AgroCloud;Backend Developer;Go,PostgreSQL;Middle;3500-2500;2026-12-01;hr@agrocloud.example',
  'AgroCloud;Data Analyst;SQL,Power BI;Junior;700-1200;2026-12-20;hr@agrocloud.example',
  'Lviv Games;Game Designer;Unity,Figma;Middle;1800-2600;2026-13-05;jobs@lvivgames.example',
  'Lviv Games;Technical Lead;C#,Unity,Azure;Lead;5500-7000;2026-11-05;jobs@lvivgames.example',
  'EduSpace;Flutter Developer;Dart,Flutter;Junior;900-1500;2026-12-15;team.hr@eduspace.example',
  'EduSpace;QA Engineer;Selenium,Python;Middle;1700-2400;2026-10-29;team.hr@eduspace.example',
  'CyberGuard;Security Engineer;Python,Linux;Senior;4500-6200;2026-11-31;hr@cyberguard.example',
  'CyberGuard;Engineering Manager;Go,AWS,Docker;Lead;6000-8000;2026-12-08;hr@cyberguard.example',
];
