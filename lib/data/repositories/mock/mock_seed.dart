import 'dart:math';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/jordan_areas.dart';
import '../../models/models.dart';
import 'mock_database.dart';

/// Realistic Jordanian demo data used when there is no backend.
class MockSeed {
  MockSeed._();

  static String _img(String n) => AppAssets.food(n);

  static void populate(MockDatabase db) {
    final now = DateTime.now();
    DateTime ago({int days = 0, int hours = 0, int minutes = 0}) =>
        now.subtract(Duration(days: days, hours: hours, minutes: minutes));

    // ---------- users ----------
    db.users['u-admin'] = AppUser(
      id: 'u-admin',
      phone: '+962790000000',
      name: 'إدارة هوم بايت',
      email: 'admin@homebite.jo',
      roles: const {UserRole.customer, UserRole.admin},
      createdAt: ago(days: 200),
    );
    db.users['u-umkhaled'] = AppUser(
      id: 'u-umkhaled',
      phone: '+962791111111',
      name: 'أم خالد العبادي',
      roles: const {UserRole.customer, UserRole.seller},
      createdAt: ago(days: 160),
    );
    db.users['u-rana'] = AppUser(
      id: 'u-rana',
      phone: '+962795551234',
      name: 'رنا محمود',
      createdAt: ago(days: 90),
    );

    // ---------- categories ----------
    const cats = [
      ('c-home', 'طبخات بيتية', 'stew'),
      ('c-mansaf', 'منسف ومناسف', 'mansaf'),
      ('c-maqluba', 'مقلوبة ومحاشي', 'maqluba'),
      ('c-popular', 'أكلات شعبية', 'shishbarak'),
      ('c-pastry', 'معجنات ومخبوزات', 'croissant'),
      ('c-sweets', 'حلويات بيتية', 'baklava'),
      ('c-cakes', 'كيك وتورتات', 'chocolate_cake'),
      ('c-healthy', 'مأكولات صحية', 'healthy_bowl'),
      ('c-mouneh', 'مونة ومواد غذائية منزلية', 'olive_oil'),
    ];
    for (var i = 0; i < cats.length; i++) {
      final c = cats[i];
      db.categories[c.$1] = FoodCategory(id: c.$1, name: c.$2, image: _img(c.$3), order: i);
    }

    // ---------- businesses ----------
    Business biz({
      required String id,
      required String owner,
      required String name,
      required String tagline,
      required String description,
      required String logo,
      required String cover,
      required List<String> cats,
      required List<String> tags,
      required String area,
      required List<String> delivery,
      required int prep,
      required int minOrder,
      int? fee,
      required double rating,
      required int reviews,
      required int orders,
      required String phone,
      bool accepting = true,
      BusinessStatus status = BusinessStatus.approved,
      List<String> docs = const [],
      int days = 120,
    }) {
      final a = JordanAreas.byName(area) ?? JordanAreas.defaultArea;
      return Business(
        id: id,
        ownerId: owner,
        name: name,
        tagline: tagline,
        description: description,
        logo: _img(logo),
        cover: _img(cover),
        categoryIds: cats,
        cuisineTags: tags,
        area: area,
        lat: a.lat,
        lng: a.lng,
        deliveryAreas: delivery,
        prepMinutes: prep,
        minOrderFils: minOrder,
        deliveryFeeFils: fee,
        rating: rating,
        reviewCount: reviews,
        ordersCount: orders,
        phone: phone,
        isAcceptingOrders: accepting,
        status: status,
        verificationDocs: docs,
        hours: DayHours.standard(open: 9 * 60, close: 23 * 60 + 30),
        createdAt: ago(days: days),
      );
    }

    final list = [
      biz(
        id: 'b-umkhaled',
        owner: 'u-umkhaled',
        name: 'مطبخ أم خالد',
        tagline: 'طبخات بيتية على أصولها',
        description:
            'من مطبخ بيتنا بخلدا، بنطبخ كل يوم طبخة طازة بنفس الطعم اللي تعودتوا عليه عند الأهل. كل شي بنعمله بإيدينا وبمكونات بلدية.',
        logo: 'maqluba',
        cover: 'stew',
        cats: ['c-home', 'c-maqluba', 'c-popular'],
        tags: ['أردني', 'طبخ بيتي'],
        area: 'خلدا',
        delivery: ['خلدا', 'تلاع العلي', 'الجبيهة', 'دابوق', 'الرابية', 'الصويفية'],
        prep: 50,
        minOrder: 4000,
        rating: 4.8,
        reviews: 214,
        orders: 860,
        phone: '+962791111111',
        days: 160,
      ),
      biz(
        id: 'b-umahmad',
        owner: 'seed-umahmad',
        name: 'سفرة أم أحمد',
        tagline: 'مناسف وولائم بيتية',
        description:
            'منسف بلدي بالجميد الكركي ولحمة بلدية طازة. بنجهّز مناسف للعزايم والمناسبات من صحن فردي لحد السدر العائلي.',
        logo: 'mansaf',
        cover: 'mansaf',
        cats: ['c-mansaf', 'c-home'],
        tags: ['أردني', 'ولائم'],
        area: 'طبربور',
        delivery: ['طبربور', 'ماركا', 'جبل الحسين', 'شفا بدران', 'الشميساني', 'الزرقاء', 'خلدا', 'الجبيهة'],
        prep: 90,
        minOrder: 6000,
        fee: 2000,
        rating: 4.9,
        reviews: 341,
        orders: 1210,
        phone: '+962792222222',
      ),
      biz(
        id: 'b-sitalkol',
        owner: 'seed-sitalkol',
        name: 'معجنات ست الكل',
        tagline: 'معجنات ومخبوزات من الفرن لبابك',
        description:
            'فطاير، كرواسون، بيتزا وخبز بيتي طازة كل صبح. عجينتنا بتتخمّر عالطريقة القديمة وبنخبزها بالطلب.',
        logo: 'croissant',
        cover: 'pastries',
        cats: ['c-pastry', 'c-popular'],
        tags: ['مخبوزات', 'فطور'],
        area: 'الجبيهة',
        delivery: ['الجبيهة', 'تلاع العلي', 'خلدا', 'شفا بدران', 'الرابية', 'الشميساني'],
        prep: 35,
        minOrder: 3000,
        rating: 4.7,
        reviews: 188,
        orders: 640,
        phone: '+962793333333',
      ),
      biz(
        id: 'b-lama',
        owner: 'seed-lama',
        name: 'حلويات بيت لمى',
        tagline: 'حلويات شرقية وغربية بيتية',
        description:
            'بقلاوة بالسمنة البلدية، مهلبية، براونيز وتيراميسو. كل شي بنعمله بكميات صغيرة عشان يضل طازة.',
        logo: 'baklava',
        cover: 'muhallabia',
        cats: ['c-sweets', 'c-cakes'],
        tags: ['حلويات شرقية', 'حلويات غربية'],
        area: 'عبدون',
        delivery: ['عبدون', 'الصويفية', 'الرابية', 'الشميساني', 'دابوق', 'خلدا', 'جبل الحسين'],
        prep: 40,
        minOrder: 3500,
        rating: 4.8,
        reviews: 156,
        orders: 520,
        phone: '+962794444444',
      ),
      biz(
        id: 'b-sara',
        owner: 'seed-sara',
        name: 'كيكات سارة',
        tagline: 'كيك وتورتات حسب الطلب',
        description:
            'كيكات أعياد ميلاد ومناسبات، كب كيك ودونات. بنصمم الكيكة متل ما بدك وبنوصلها بأمان لباب البيت.',
        logo: 'chocolate_cake',
        cover: 'layer_cake',
        cats: ['c-cakes', 'c-sweets'],
        tags: ['كيك', 'مناسبات'],
        area: 'دابوق',
        delivery: ['دابوق', 'خلدا', 'عبدون', 'الصويفية', 'تلاع العلي', 'الجبيهة', 'الرابية'],
        prep: 120,
        minOrder: 5000,
        fee: 2500,
        rating: 4.9,
        reviews: 97,
        orders: 310,
        phone: '+962795555555',
      ),
      biz(
        id: 'b-reem',
        owner: 'seed-reem',
        name: 'مطبخ ريم الصحي',
        tagline: 'أكل صحي وطيب',
        description:
            'وجبات متوازنة وقليلة الدهون، بولات وسلطات طازة، مناسبة للدايت بدون ما تتنازل عن الطعم.',
        logo: 'healthy_bowl',
        cover: 'salad',
        cats: ['c-healthy'],
        tags: ['صحي', 'نباتي'],
        area: 'الصويفية',
        delivery: ['الصويفية', 'عبدون', 'الرابية', 'دابوق', 'خلدا', 'الشميساني'],
        prep: 30,
        minOrder: 3500,
        rating: 4.6,
        reviews: 73,
        orders: 280,
        phone: '+962796666666',
      ),
      biz(
        id: 'b-mouneh',
        owner: 'seed-mouneh',
        name: 'مونة الدار',
        tagline: 'مونة بلدية من خير البلد',
        description:
            'زيت زيتون من معاصر عجلون، زعتر بلدي، لبنة مكعزلة، مكدوس ومربيات بيتية. مونة متل مونة الستات زمان.',
        logo: 'olive_oil',
        cover: 'pantry',
        cats: ['c-mouneh'],
        tags: ['مونة', 'بلدي'],
        area: 'شفا بدران',
        delivery: [],
        prep: 60,
        minOrder: 5000,
        fee: 2500,
        rating: 4.8,
        reviews: 129,
        orders: 450,
        phone: '+962797777777',
      ),
      biz(
        id: 'b-fatima',
        owner: 'seed-fatima',
        name: 'مطبخ الحجة فاطمة',
        tagline: 'أكلات شعبية زي أكل ستّك',
        description:
            'شيشبرك، سمبوسك وفطور بيتي بإيد الحجة. بنطبخ بالطلب وبكميات محدودة كل يوم.',
        logo: 'shishbarak',
        cover: 'sambousek',
        cats: ['c-popular', 'c-home'],
        tags: ['شعبي', 'شامي'],
        area: 'جبل الحسين',
        delivery: ['جبل الحسين', 'الشميساني', 'ماركا', 'طبربور', 'الرابية'],
        prep: 60,
        minOrder: 4000,
        rating: 4.7,
        reviews: 201,
        orders: 700,
        phone: '+962798888888',
        accepting: false,
      ),
      biz(
        id: 'b-abuabed',
        owner: 'seed-abuabed',
        name: 'مشاوي أبو العبد البيتية',
        tagline: 'مشاوي عالفحم بتتبيلة البيت',
        description:
            'شيش طاووق وكباب ولحمة مشكلة متبلة بتتبيلة أبو العبد، مشوية عالفحم وبتوصلك سخنة.',
        logo: 'shish_tawook',
        cover: 'mixed_grill',
        cats: ['c-home', 'c-popular'],
        tags: ['مشاوي', 'أردني'],
        area: 'ماركا',
        delivery: ['ماركا', 'طبربور', 'جبل الحسين', 'الشميساني', 'الزرقاء', 'شفا بدران'],
        prep: 45,
        minOrder: 5000,
        rating: 4.5,
        reviews: 88,
        orders: 390,
        phone: '+962799999999',
      ),
      biz(
        id: 'b-teta',
        owner: 'seed-teta',
        name: 'معمول تيتا',
        tagline: 'معمول وكعك العيد',
        description: 'معمول بالتمر والجوز والفستق بوصفة تيتا، وكعك بالسمسم للعيد والضيافة.',
        logo: 'cookies',
        cover: 'cookies',
        cats: ['c-sweets'],
        tags: ['حلويات شرقية'],
        area: 'السلط',
        delivery: ['السلط', 'خلدا', 'دابوق'],
        prep: 60,
        minOrder: 5000,
        rating: 0,
        reviews: 0,
        orders: 0,
        phone: '+962781234567',
        status: BusinessStatus.pending,
        docs: ['هوية شخصية', 'شهادة خلو أمراض'],
        days: 2,
      ),
    ];
    for (final b in list) {
      db.businesses[b.id] = b;
    }

    // ---------- products ----------
    var n = 0;
    void p(
      String biz,
      String name,
      String desc,
      int price,
      String img,
      String cat, {
      String unit = '',
      int qty = 12,
      int prep = 45,
      List<OptionGroup> options = const [],
      List<Addon> addons = const [],
      double rating = 4.7,
      int reviews = 20,
      int sold = 60,
      List<String> tags = const [],
      bool available = true,
    }) {
      n++;
      final id = 'p-$n';
      db.products[id] = Product(
        id: id,
        businessId: biz,
        businessName: db.businesses[biz]!.name,
        name: name,
        description: desc,
        priceFils: price,
        image: _img(img),
        categoryId: cat,
        unitLabel: unit,
        tags: tags,
        availableQty: qty,
        prepMinutes: prep,
        isAvailable: available,
        optionGroups: options,
        addons: addons,
        rating: rating,
        reviewCount: reviews,
        soldCount: sold,
        createdAt: ago(days: 100 - n),
      );
    }

    OptionGroup size(List<(String, int)> c, {String title = 'الحجم'}) => OptionGroup(
          id: 'g-$title-${c.length}-${c.first.$1}',
          title: title,
          choices: [
            for (var i = 0; i < c.length; i++)
              OptionChoice(id: 'ch-${c[i].$1}-$i', name: c[i].$1, priceDeltaFils: c[i].$2),
          ],
        );
    Addon add(String name, int price) => Addon(id: 'a-$name', name: name, priceFils: price);

    final sides = [add('لبن رايب', 750), add('سلطة عربية', 1000), add('صنوبر ولوز محمّص', 1500)];

    // مطبخ أم خالد
    p('b-umkhaled', 'مقلوبة دجاج بيتية',
        'مقلوبة بيتية على أصولها، مع دجاج طازج وخضار وبنفس الطعم اللي بتحبه.', 4500, 'maqluba', 'c-maqluba',
        unit: 'صحن فردي', qty: 14, prep: 60, rating: 4.9, reviews: 132, sold: 420,
        options: [size([('صحن فردي', 0), ('وسط (2-3 أشخاص)', 5000), ('عائلي (5-6 أشخاص)', 11500)])],
        addons: sides, tags: ['مقلوبة', 'دجاج', 'أردني']);
    p('b-umkhaled', 'مقلوبة زهرة وباذنجان',
        'رز متبل مع زهرة وباذنجان مقلي ولحمة مفرومة، وبتنقلب قدامك عالصينية.', 4000, 'rice_veg', 'c-maqluba',
        unit: 'صحن فردي', qty: 8, prep: 60, rating: 4.8, reviews: 64, sold: 210,
        options: [size([('صحن فردي', 0), ('عائلي (5-6 أشخاص)', 10000)])], addons: sides, tags: ['مقلوبة', 'نباتي']);
    p('b-umkhaled', 'بامية باللحمة مع رز',
        'بامية خضرا مطبوخة مع لحمة بلدية وصلصة بندورة وثوم وكزبرة، مع رز بالشعيرية.', 5000, 'stew', 'c-home',
        unit: 'صحن', qty: 10, prep: 45, rating: 4.7, reviews: 51, sold: 180, tags: ['طبخة', 'لحمة']);
    p('b-umkhaled', 'صينية دجاج محمّر بالفرن',
        'نص جاجة متبلة بالليمون والثوم والسماق، محمّرة بالفرن مع بطاطا.', 6500, 'roast_chicken', 'c-home',
        unit: 'نص جاجة', qty: 6, prep: 50, rating: 4.8, reviews: 77, sold: 240,
        options: [size([('نص جاجة', 0), ('جاجة كاملة', 5500)])], addons: [add('ثومية زيادة', 500), add('خبز طابون', 500)],
        tags: ['دجاج', 'فرن']);
    p('b-umkhaled', 'دجاج بالكاري والكريمة',
        'قطع دجاج بصلصة الكاري والكريمة مع رز بسمتي. وصفة البيت اللي بحبوها الولاد.', 5500, 'curry', 'c-home',
        unit: 'صحن', qty: 0, prep: 40, rating: 4.6, reviews: 22, sold: 90, tags: ['دجاج']);

    // سفرة أم أحمد
    p('b-umahmad', 'منسف بلدي بالجميد الكركي',
        'لحمة خروف بلدية مطبوخة بالجميد الكركي، عالشراك والرز، ومزيّن باللوز والصنوبر.', 9000, 'mansaf', 'c-mansaf',
        unit: 'صحن فردي', qty: 20, prep: 120, rating: 4.9, reviews: 288, sold: 980,
        options: [size([('صحن فردي', 0), ('منسف 3 أشخاص', 16000), ('سدر عائلي (8 أشخاص)', 52000)])],
        addons: [add('جميد إضافي', 1500), add('شراك زيادة', 500), add('لبن رايب', 750)],
        tags: ['منسف', 'لحمة', 'أردني']);
    p('b-umahmad', 'منسف دجاج',
        'نسخة أخف من المنسف، دجاج بلدي مطبوخ بالجميد مع رز أصفر ومكسرات.', 6000, 'mansaf', 'c-mansaf',
        unit: 'صحن فردي', qty: 15, prep: 90, rating: 4.7, reviews: 96, sold: 410,
        options: [size([('صحن فردي', 0), ('منسف 3 أشخاص', 11000)])], addons: [add('جميد إضافي', 1500)],
        tags: ['منسف', 'دجاج']);
    p('b-umahmad', 'رز بالخلطة مع لحمة',
        'رز بالبهارات واللحمة المفرومة والمكسرات، طبق العزايم الأساسي.', 5500, 'rice_veg', 'c-home',
        unit: 'صحن', qty: 12, prep: 60, rating: 4.6, reviews: 41, sold: 150, tags: ['رز', 'ولائم']);

    // معجنات ست الكل
    p('b-sitalkol', 'كرواسون زعتر وجبنة',
        'كرواسون بالزبدة محشي زعتر بلدي وجبنة عكاوي، طالع من الفرن سخن.', 3000, 'croissant', 'c-pastry',
        unit: 'علبة 6 حبات', qty: 25, prep: 30, rating: 4.8, reviews: 70, sold: 380,
        options: [size([('6 حبات', 0), ('12 حبة', 2700)], title: 'العدد')], tags: ['فطور', 'معجنات']);
    p('b-sitalkol', 'معجنات مشكلة للضيافة',
        'فطاير سبانخ، جبنة، لحمة ومحمرة، مثالية للعزايم والسهرات.', 7000, 'pastries', 'c-pastry',
        unit: '20 قطعة', qty: 15, prep: 45, rating: 4.7, reviews: 55, sold: 260,
        options: [size([('20 قطعة', 0), ('40 قطعة', 6500)], title: 'العدد')], tags: ['ضيافة', 'معجنات']);
    p('b-sitalkol', 'خبز بيتي بالسمسم',
        'رغيف خبز بيتي طري من طحين قمح بلدي مع سمسم محمّص.', 1500, 'bread', 'c-pastry',
        unit: 'رغيف كبير', qty: 30, prep: 25, rating: 4.6, reviews: 28, sold: 190, tags: ['خبز']);
    p('b-sitalkol', 'خبز قمح كامل',
        'خبز صحي من القمح الكامل والشوفان، بدون مواد حافظة.', 2000, 'bread_wheat', 'c-healthy',
        unit: 'رغيف', qty: 18, prep: 25, rating: 4.5, reviews: 19, sold: 110, tags: ['خبز', 'صحي']);
    p('b-sitalkol', 'بيتزا بيتية عالحطب',
        'عجينة رقيقة مع صلصة بندورة بيتية وجبنة موزاريلا وخضار طازة.', 5500, 'pizza', 'c-pastry',
        unit: 'حجم وسط', qty: 10, prep: 35, rating: 4.6, reviews: 33, sold: 140,
        options: [size([('وسط', 0), ('كبير', 2000)])], tags: ['بيتزا']);

    // حلويات بيت لمى
    p('b-lama', 'بقلاوة بيتية بالفستق',
        'رقائق بقلاوة مدهونة بالسمنة البلدية ومحشية فستق حلبي، قطرها خفيف.', 6000, 'baklava', 'c-sweets',
        unit: 'نص كيلو', qty: 16, prep: 30, rating: 4.9, reviews: 98, sold: 350,
        options: [size([('نص كيلو', 0), ('كيلو', 5500)], title: 'الوزن')], tags: ['حلويات شرقية', 'فستق']);
    p('b-lama', 'مهلبية بالفراولة',
        'مهلبية ناعمة بماء الورد مع صوص فراولة طبيعي.', 1500, 'muhallabia', 'c-sweets',
        unit: 'كاسة', qty: 20, prep: 20, rating: 4.7, reviews: 45, sold: 300,
        options: [size([('كاسة', 0), ('4 كاسات', 4000)], title: 'العدد')], tags: ['حلويات']);
    p('b-lama', 'كوكيز بالشوكولاتة',
        'كوكيز طري من جوا ومقرمش من برا مع قطع شوكولاتة بلجيكية.', 4000, 'cookies', 'c-sweets',
        unit: 'علبة 12 حبة', qty: 14, prep: 25, rating: 4.8, reviews: 61, sold: 270, tags: ['حلويات غربية']);
    p('b-lama', 'براونيز شوكولاتة',
        'براونيز غني بالشوكولاتة الداكنة، مثالي مع فنجان قهوة.', 5000, 'brownies', 'c-sweets',
        unit: '9 قطع', qty: 10, prep: 30, rating: 4.8, reviews: 39, sold: 200, tags: ['شوكولاتة']);
    p('b-lama', 'تيراميسو بيتي',
        'طبقات بسكويت مغموس بالقهوة مع كريمة الماسكاربوني وكاكاو.', 3500, 'tiramisu', 'c-sweets',
        unit: 'علبة فردية', qty: 2, prep: 20, rating: 4.7, reviews: 30, sold: 160, tags: ['حلويات غربية']);

    // كيكات سارة
    p('b-sara', 'كيكة شوكولاتة بالطبقات',
        'كيكة إسفنجية بالشوكولاتة مع كريمة غاناش، بتكفي 10-12 شخص.', 18000, 'chocolate_cake', 'c-cakes',
        unit: 'كيكة كاملة', qty: 5, prep: 180, rating: 4.9, reviews: 42, sold: 120,
        options: [size([('10-12 شخص', 0), ('20 شخص', 12000)])],
        addons: [add('كتابة اسم عالكيكة', 1000), add('شموع', 500)], tags: ['كيك', 'عيد ميلاد']);
    p('b-sara', 'كيكة التوت والكريمة',
        'كيكة فانيلا خفيفة مع كريمة طازة وتوت أسود وفراولة.', 22000, 'berry_cake', 'c-cakes',
        unit: 'كيكة كاملة', qty: 4, prep: 180, rating: 4.9, reviews: 28, sold: 80,
        addons: [add('كتابة اسم عالكيكة', 1000)], tags: ['كيك', 'فواكه']);
    p('b-sara', 'كيكة فانيلا بالتوت الأحمر',
        'طبقات فانيلا وتوت أحمر طازة، خفيفة ومش كتير حلوة.', 20000, 'raspberry_cake', 'c-cakes',
        unit: 'كيكة كاملة', qty: 4, prep: 180, rating: 4.8, reviews: 19, sold: 60, tags: ['كيك']);
    p('b-sara', 'كيكة مناسبات حسب الطلب',
        'صمم كيكتك: الطعم، الألوان والكتابة. اكتبلنا التفاصيل بالملاحظات.', 30000, 'layer_cake', 'c-cakes',
        unit: 'كيكة', qty: 3, prep: 1440, rating: 5.0, reviews: 14, sold: 40,
        options: [size([('شوكولاتة', 0), ('فانيلا', 0), ('ريد فيلفت', 3000)], title: 'الطعم')],
        tags: ['مناسبات']);
    p('b-sara', 'كب كيك مشكل',
        'كب كيك بنكهات مختلفة مع كريمة ملونة، حلو للحفلات.', 6000, 'cupcakes', 'c-cakes',
        unit: '6 حبات', qty: 12, prep: 90, rating: 4.7, reviews: 26, sold: 140, tags: ['كب كيك']);
    p('b-sara', 'كب كيك أعياد ميلاد',
        'كب كيك فانيلا مع كريمة وردية وسبرنكلز ملونة.', 7000, 'birthday_cupcake', 'c-cakes',
        unit: '6 حبات', qty: 10, prep: 90, rating: 4.8, reviews: 18, sold: 90, tags: ['عيد ميلاد']);
    p('b-sara', 'دونات بيتي',
        'دونات طري مغطى بالشوكولاتة والسبرنكلز.', 5000, 'donuts', 'c-sweets',
        unit: '6 حبات', qty: 15, prep: 60, rating: 4.6, reviews: 22, sold: 130, tags: ['حلويات غربية']);
    p('b-sara', 'تارت الشوكولاتة',
        'تارت بالشوكولاتة الداكنة مع تين طازة وفستق.', 15000, 'chocolate_tart', 'c-cakes',
        unit: 'تارت كبير', qty: 3, prep: 180, rating: 4.8, reviews: 11, sold: 35, tags: ['شوكولاتة']);

    // مطبخ ريم الصحي
    p('b-reem', 'سلطة الخضار والفواكه',
        'خس، سبانخ، فراولة، جبنة فيتا ومكسرات مع صوص الرمان.', 3500, 'salad', 'c-healthy',
        unit: 'بول', qty: 20, prep: 15, rating: 4.6, reviews: 25, sold: 160,
        addons: [add('صدر دجاج مشوي', 1500)], tags: ['صحي', 'سلطة']);
    p('b-reem', 'بول كينوا وخضار مشوية',
        'كينوا مع خضار مشوية وحمص وأفوكادو وصوص طحينة خفيف.', 5000, 'quinoa', 'c-healthy',
        unit: 'بول', qty: 15, prep: 20, rating: 4.7, reviews: 31, sold: 150, tags: ['صحي', 'نباتي']);
    p('b-reem', 'بول دجاج وبيض',
        'صدر دجاج مشوي، بيض مسلوق، أفوكادو، ملفوف وخضار طازة. 520 سعرة تقريباً.', 5500, 'chicken_bowl', 'c-healthy',
        unit: 'بول', qty: 12, prep: 20, rating: 4.7, reviews: 27, sold: 140, tags: ['صحي', 'بروتين']);
    p('b-reem', 'بول نباتي ملون',
        'خضار طازة، حمص، أفوكادو وبذور، مع صوص ليمون وزيت زيتون.', 4500, 'healthy_bowl', 'c-healthy',
        unit: 'بول', qty: 14, prep: 15, rating: 4.5, reviews: 16, sold: 90, tags: ['نباتي']);
    p('b-reem', 'بان كيك شوفان بالعسل',
        'بان كيك صحي من الشوفان والموز، مع عسل بلدي وفواكه.', 4000, 'pancakes', 'c-healthy',
        unit: '5 حبات', qty: 10, prep: 20, rating: 4.6, reviews: 20, sold: 100, tags: ['فطور', 'صحي']);

    // مونة الدار
    p('b-mouneh', 'زيت زيتون بلدي - عجلون',
        'زيت زيتون بكر من قطفة هالسنة، معصور على البارد بمعاصر عجلون.', 22000, 'olive_oil', 'c-mouneh',
        unit: 'غالون 4 لتر', qty: 30, prep: 30, rating: 4.9, reviews: 64, sold: 300,
        options: [size([('4 لتر', 0), ('تنكة 16 لتر', 60000)])], tags: ['زيت', 'بلدي']);
    p('b-mouneh', 'سلة مونة الدار',
        'زعتر بلدي، لبنة مكعزلة بالزيت، مكدوس، زيتون أخضر ومربى. هدية حلوة للأهل.', 15000, 'pantry', 'c-mouneh',
        unit: 'سلة', qty: 8, prep: 60, rating: 4.8, reviews: 33, sold: 120, tags: ['مونة', 'هدايا']);
    p('b-mouneh', 'مربى حمضيات بيتي',
        'مربى برتقال وكلمنتينا بقشرها، مطبوخ عالنار الهادية.', 3000, 'citrus', 'c-mouneh',
        unit: 'مرطبان 500 غم', qty: 25, prep: 20, rating: 4.7, reviews: 21, sold: 140, tags: ['مربى']);

    // مطبخ الحجة فاطمة
    p('b-fatima', 'شيشبرك باللبن',
        'عجينة رقيقة محشية لحمة مفرومة، مطبوخة باللبن مع تقلية الثوم والكزبرة.', 5000, 'shishbarak', 'c-popular',
        unit: 'صحن', qty: 10, prep: 70, rating: 4.9, reviews: 110, sold: 420, tags: ['شعبي', 'لبن']);
    p('b-fatima', 'سمبوسك لحمة مقلي',
        'سمبوسك محشي لحمة وبصل وصنوبر، مقرمش ومثالي لرمضان والعزايم.', 4000, 'sambousek', 'c-popular',
        unit: 'دزينة', qty: 20, prep: 40, rating: 4.7, reviews: 66, sold: 300,
        options: [size([('مقلي', 0), ('مجمّد للقلي بالبيت', 0)], title: 'التحضير')], tags: ['شعبي']);
    p('b-fatima', 'فطور بيتي متكامل',
        'بيض، حمص، فول، لبنة، زيتون، خضرة وخبز طابون. فطور الجمعة متل ما لازم.', 6000, 'breakfast', 'c-popular',
        unit: 'لشخصين', qty: 8, prep: 30, rating: 4.8, reviews: 40, sold: 210, tags: ['فطور']);

    // مشاوي أبو العبد
    p('b-abuabed', 'مشاوي مشكلة عالفحم',
        'كباب، شيش طاووق وأوصال لحمة مع خبز وبصل وبندورة مشوية.', 12000, 'mixed_grill', 'c-home',
        unit: 'كيلو', qty: 10, prep: 45, rating: 4.6, reviews: 48, sold: 200,
        options: [size([('نص كيلو', -5500), ('كيلو', 0)], title: 'الوزن')],
        addons: [add('ثومية', 500), add('حمص', 1000), add('متبل', 1000)], tags: ['مشاوي']);
    p('b-abuabed', 'شيش طاووق',
        'صدر دجاج متبل باللبن والبهارات، مشوي عالفحم مع ثومية وبطاطا.', 6000, 'shish_tawook', 'c-home',
        unit: '4 أسياخ', qty: 18, prep: 35, rating: 4.5, reviews: 36, sold: 230, addons: [add('ثومية زيادة', 500)],
        tags: ['مشاوي', 'دجاج']);
    p('b-abuabed', 'ستيك لحمة مع سلطة',
        'شرائح لحمة بلدية مشوية مع سلطة خضرا ومكسرات.', 8000, 'steak_salad', 'c-healthy',
        unit: 'صحن', qty: 6, prep: 30, rating: 4.4, reviews: 12, sold: 60, tags: ['لحمة', 'صحي']);

    // معمول تيتا (pending approval)
    p('b-teta', 'معمول تمر وجوز', 'معمول بالسميد والسمنة البلدية، محشي تمر وجوز.', 8000, 'cookies', 'c-sweets',
        unit: 'كيلو', qty: 10, rating: 0, reviews: 0, sold: 0);

    // ---------- reviews ----------
    const names = ['رنا م.', 'أبو يزن', 'دانة', 'محمد ع.', 'سلمى', 'عمر الحسن', 'ليث', 'هبة خ.', 'نور', 'أم سيف'];
    const comments = [
      (5, 'الأكل طيب كتير وطعمه متل أكل أمي، الله يعطيكم العافية'),
      (5, 'وصل سخن ومرتب، والكمية بتكفي وزيادة'),
      (4, 'التوصيل تأخر شوي بس الطعم بيستاهل'),
      (5, 'نظافة وترتيب وطعم بيجنن، أكيد رح أرجع أطلب'),
      (5, 'أحلى شي إنه أكل بيت حقيقي مش مطاعم'),
      (4, 'طيب بس كان بدها ملح أكتر شوي'),
      (5, 'كل مرة بطلب منهم وما بخيبوا الظن'),
      (5, 'التغليف كتير مرتب وكل شي واصل بوقته'),
    ];
    final rnd = Random(7);
    var r = 0;
    for (final b in db.businesses.values.where((b) => b.isApproved)) {
      final prods = db.products.values.where((x) => x.businessId == b.id).toList();
      for (var i = 0; i < 4; i++) {
        r++;
        final c = comments[(r * 3 + i) % comments.length];
        final prod = prods[rnd.nextInt(prods.length)];
        db.reviews['r-$r'] = Review(
          id: 'r-$r',
          orderId: 'seed',
          businessId: b.id,
          productIds: [prod.id],
          customerId: 'seed-customer-$r',
          customerName: names[r % names.length],
          rating: c.$1,
          comment: c.$2,
          createdAt: ago(days: 1 + rnd.nextInt(40), hours: rnd.nextInt(20)),
        );
      }
    }

    // ---------- promotions ----------
    db.promotions['promo-1'] = Promotion(
      id: 'promo-1',
      code: 'AHLA10',
      title: 'أهلا فيك بهوم بايت!',
      subtitle: 'خصم 10٪ على طلبك باستخدام كود AHLA10',
      image: _img('platter'),
      type: PromoType.percent,
      value: 10,
      minSubtotalFils: 5000,
      maxDiscountFils: 3000,
    );
    db.promotions['promo-2'] = Promotion(
      id: 'promo-2',
      code: 'MANSAF2',
      title: 'عزومة الجمعة عنا',
      subtitle: 'دينارين خصم على المناسف فوق 12 دينار',
      image: _img('mansaf'),
      type: PromoType.fixed,
      value: 2000,
      minSubtotalFils: 12000,
      categoryId: 'c-mansaf',
    );
    db.promotions['promo-3'] = Promotion(
      id: 'promo-3',
      code: 'HELWE',
      title: 'حلّي تمّك',
      subtitle: 'توصيل مجاني للحلويات فوق 8 دنانير',
      image: _img('baklava'),
      type: PromoType.freeDelivery,
      minSubtotalFils: 8000,
      categoryId: 'c-sweets',
    );

    db.settings = const PlatformSettings(defaultDeliveryFeeFils: 1500);

    // ---------- order history for the demo seller (analytics) ----------
    final rana = db.users['u-rana']!;
    final ranaAddress = Address(
      id: 'addr-rana',
      label: 'البيت',
      area: 'تلاع العلي',
      street: 'شارع وصفي التل',
      building: '18',
      floor: '3',
      details: 'جنب صيدلية الشفاء',
      lat: 32.0050,
      lng: 35.8630,
    );
    db.addresses['u-rana'] = [ranaAddress];
    final umKhaled = db.businesses['b-umkhaled']!;
    final ukProducts = db.products.values.where((x) => x.businessId == umKhaled.id).toList();
    const customers = ['رنا محمود', 'سامر الخطيب', 'آلاء يوسف', 'أحمد الزعبي', 'ديما حداد', 'خالد النسور'];

    Order mkOrder(int i, OrderStatus status, DateTime at) {
      final count = 1 + rnd.nextInt(2);
      final items = <OrderItem>[];
      for (var k = 0; k < count; k++) {
        final prod = ukProducts[(i + k) % 4];
        items.add(OrderItem(
          productId: prod.id,
          name: prod.name,
          image: prod.image,
          unitPriceFils: prod.priceFils,
          quantity: 1 + rnd.nextInt(3),
          optionsSummary: prod.optionGroups.isNotEmpty ? '${prod.optionGroups.first.title}: ${prod.optionGroups.first.choices.first.name}' : '',
        ));
      }
      final subtotal = items.fold<int>(0, (s, it) => s + it.lineTotalFils);
      db.orderCounter++;
      final steps = OrderStatusX.progressSteps;
      final reached = status == OrderStatus.cancelled
          ? [OrderStatus.pending]
          : steps.sublist(0, steps.indexOf(status) + 1);
      final history = [
        for (var s = 0; s < reached.length; s++) StatusEvent(reached[s], at.add(Duration(minutes: s * 12))),
        if (status == OrderStatus.cancelled) StatusEvent(OrderStatus.cancelled, at.add(const Duration(minutes: 5)), 'خلصت الكمية'),
      ];
      return Order(
        id: 'o-seed-$i',
        code: 'HB-${db.orderCounter}',
        customerId: i % 3 == 0 ? rana.id : 'seed-customer-$i',
        customerName: i % 3 == 0 ? rana.name : customers[i % customers.length],
        customerPhone: i % 3 == 0 ? rana.phone : '+96279${5000000 + i * 131}',
        businessId: umKhaled.id,
        businessOwnerId: umKhaled.ownerId,
        businessName: umKhaled.name,
        businessLogo: umKhaled.logo,
        businessPhone: umKhaled.phone,
        items: items,
        subtotalFils: subtotal,
        deliveryFeeFils: db.settings.defaultDeliveryFeeFils,
        address: ranaAddress,
        status: status,
        statusHistory: history,
        estimatedMinutes: 70,
        cancelReason: status == OrderStatus.cancelled ? 'خلصت الكمية' : null,
        reviewed: status == OrderStatus.delivered,
        createdAt: at,
        updatedAt: history.last.at,
      );
    }

    // About two months of history so the monthly comparison is meaningful.
    for (var i = 0; i < 56; i++) {
      final day = 58 - (i * 58 ~/ 55);
      final status = i == 11 ? OrderStatus.cancelled : OrderStatus.delivered;
      final o = mkOrder(i, status, ago(days: day, hours: 2 + rnd.nextInt(8)));
      db.orders[o.id] = o;
    }
    final pendingOrder = mkOrder(100, OrderStatus.pending, ago(minutes: 4));
    final preparingOrder = mkOrder(101, OrderStatus.preparing, ago(minutes: 35));
    db.orders[pendingOrder.id] = pendingOrder;
    db.orders[preparingOrder.id] = preparingOrder;
    db.notifications['n-seed-1'] = AppNotification(
      id: 'n-seed-1',
      userId: umKhaled.ownerId,
      title: 'طلب جديد ${pendingOrder.code}',
      body: '${pendingOrder.customerName} طلب ${pendingOrder.itemCount} أصناف',
      orderId: pendingOrder.id,
      forSeller: true,
      createdAt: pendingOrder.createdAt,
    );
  }
}
