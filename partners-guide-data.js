/* إعدادات عرض دليل شركاء النجاح (التصنيفات والمراحل فقط).
   الجهات والخدمات تُدار من لوحة التحكم (تبويب «دليل الشركاء») وتُخدَم من قاعدة البيانات بعد التحقق من الصلاحية. */
window.GUIDE_DATA = {
 "categories": [
  {
   "id": "fund",
   "name": "تمويل ومنح",
   "icon": "coins",
   "count": 44
  },
  {
   "id": "invest",
   "name": "استثمار",
   "icon": "trend",
   "count": 14
  },
  {
   "id": "mentor",
   "name": "إرشاد واستشارات",
   "icon": "chat",
   "count": 29
  },
  {
   "id": "incub",
   "name": "احتضان وتسريع",
   "icon": "rocket",
   "count": 24
  },
  {
   "id": "train",
   "name": "تدريب وتأهيل",
   "icon": "book",
   "count": 22
  },
  {
   "id": "prod",
   "name": "تطوير المنتجات والنماذج",
   "icon": "cube",
   "count": 48
  },
  {
   "id": "tech",
   "name": "بنية تقنية وسحابية",
   "icon": "cloud",
   "count": 35
  },
  {
   "id": "space",
   "name": "مساحات ومختبرات",
   "icon": "flask",
   "count": 10
  },
  {
   "id": "market",
   "name": "أسواق وتوسع",
   "icon": "globe",
   "count": 32
  },
  {
   "id": "compete",
   "name": "مسابقات وفعاليات",
   "icon": "trophy",
   "count": 7
  },
  {
   "id": "ip",
   "name": "بحث وملكية فكرية وتنظيم",
   "icon": "scale",
   "count": 23
  }
 ],
 "stages": [
  {
   "id": "idea",
   "name": "لديّ فكرة",
   "desc": "أبحث عن توجيه وتدريب واحتضان",
   "cats": [
    "train",
    "mentor",
    "incub",
    "compete"
   ]
  },
  {
   "id": "proto",
   "name": "أبني نموذجًا أوليًا",
   "desc": "أحتاج دعمًا في تطوير المنتج وبنيته التقنية",
   "cats": [
    "prod",
    "space",
    "tech",
    "fund",
    "mentor"
   ]
  },
  {
   "id": "growth",
   "name": "جاهز للنمو والتوسع",
   "desc": "أبحث عن تمويل واستثمار وأسواق جديدة",
   "cats": [
    "fund",
    "invest",
    "market",
    "incub",
    "tech"
   ]
  }
 ]
};
