import 'customer.dart';
import 'matching_engine.dart';
import 'option_generator.dart';
import 'recipe.dart';

/// One line per level, one word per customer (see [Recipe.parse] for letters).
/// `-v` after a recipe means "no olives please".
const _menu = <String>[
  // 1–10 · say hello to matching
  'p m', 'v p t', 'c m v', 'k p c', 'pm k tv', //
  'a pk mc', 'pa vm tk', 'b pc mk', 'tb pv ak', 'pb mt ac',
  // 11–20 · shapes
  'So pm Sck', 'Spm ov Sak', 'Hp Spo Htb', 'Hph mo Sch', 'Hkc Shm pbo', //
  'Xpv Hma Xck', 'Xs Spsk Hmv', 'Xmsb Sahk Htv', 'Hpkc Xtob Ssv', 'Xpma Hshc Skob',
  // 21–35 · sauces, cheddar
  'Ppym ckv Psoa', 'Cpmv Pykb Cahc', 'PCpko msv CHtbo', 'Wpmc Wahk Pstv', 'WHpbo CSmky Wscv', //
  'jpm Wjka PCtob', 'WCjhv Xpkmo Pjsc', 'Qpoc Qhkj SWmtb', 'QHsma PXpvk QCohj', 'Qpmkv WSyba CHjoc', //
  'npm Pnya WXnkc', 'QSnhko Pnpmt CHsav', 'WHnpcv QXjkh PCSmyo', 'PCpsov WQhka XCnmbt', 'QHpjak WSnyvm PXhoc',
  // 36–50 · crusts, then sizes
  'Kpmz Npcv Khok', 'KPznt NWpja KSmsv', 'Upmk UHzcv NCsob', 'UQhok KXpyn NPSzma', 'Ipmc Bpmc IKvzk', //
  'BUsok IHntm BPhaj', 'IXpkv BNWzmc ISQhjo', 'BKCpnay IUPmkt BHsvc', 'IQzhoc BXWpnb INSkam', 'BUHpmjo IKPcvyh BSCzat', //
  'IUWpska BNQmcoh IXCnvt', 'BKHPzpmc IUSQhkva BNXyob', 'INWCsnmj BUXpkc IKHQtzao', 'BSUPhmvy INHCpack BKWXzjs', 'IUXQpnzo BHNPmkst ISKChcjv',
  // 51–65 · picture lists, "no thank you"
  'pmkc-v PSahot Wnzjb', 'Hpsvk-o Chmca QXzytn', 'KPpmbo-a SWkcvh Ujsaz', 'NQnpcko IHmtva-b CSzhjy', 'UWpmkov-c PXsabz BCnhot', //
  'KHpjvcm-k QSmozha Inkstb', 'BUPymkoc-p CXhavn WKspcz', 'NSWpkbto-m UHQzcjh CPmvan', 'IXKpsmoc-j BWnyakv QUhbzt', 'CHpmkva-o PSKjsnct NXWzhob', //
  'UQpcoka-h IWHmnvyz BPCsjbk', 'KSQhmkov-s UXPpzact INCtnbj', 'BHWpsckm-v NQXzonah UPSymkj', 'IUCpahvo-k KXWsmcnt BNPHzbkj', 'KQCpmovs-a UWSnhkyc IXPzjtab',
  // 66–80 · a friend waits in line
  'Upmkcv PHsnoah KWzjtb-p', 'NXpkavo QSmhcy-n UCznst', 'BKPpmzoc IWHhnak-v XQsjvy', 'UHCpskov NPmnyah-t SWzcjkb', 'IKQpmacb BUXshvn-o PCtzko', //
  'NWSpnokj KHQmsvac-y UPhzbt', 'UXWpcmko BQCshanv-m KPyzjk', 'IHUppkva KSCmnoch-s QNztjb', 'BXKPpszmk UWnhcoa-j HQyvbk', 'NCSpmvoj IUPskahc-z KXWtnbo', //
  'KQHpzkcn UPSmhoav-b BWXsyjk', 'UCXpmabk NQhnzco-v IPHtjvo', 'BWKSpsnkv UHPmzcah-k QXyojb', 'IQUpmzjo KPXshnvk-c NWCytab', 'BUHWpskmc NSQhzonv-a KXCPyjbt',
  // 81–100 · master chef: halves, two tickets, memory
  'pm/kc Hsv/ob Phm/zt', 'Upk/mv QSas/nc Wzh/yb', 'XPpo/ck KHmn/sa Cvz/hj', 'NWpmk/cv UQhs/oa SPzt/nb', 'Kpkcvo UXms/hak PHpz/jc', //
  'BQpm/svk IWzo/chn KSCya/jb', 'UHPpcz/mk NXhsa/ov QCnkm/pt', 'Spmkcv UWXso/nah BKPzj/yvk', 'IHQpmo/ck UCSsz/hva NPXnb/tk', 'KWpkv/mzo BUPHhc/sna QXjy/ob', //
  'UPSpmc/kov NWHsz/hna BCXyk/jb', 'KQXpso/mck IUHzav/nh PWpmkco', 'BUCpkm/zvc NPSsho/anj KHQyt/bkz', 'IXWpmz/oks UQSncv/hap BKPHjt/ky', 'NHCpso/mkv KPXzac/hno UWSpmckj', //
  'BKWSpkz/mco UPHshv/ank IQXyb/jt', 'UCXpmv/kos NWHzcn/haj KPSQmy/bk', 'BUQHpsk/mvz KXPnoc/hma IWSCtj/yb', 'NPSpzo/mkc UWXshn/vak BKCHjyb/po', 'BUHPpmk/svz KWXCnoh/cap IUSQpmkcoz',
];

class LevelSpec {
  const LevelSpec({
    required this.number,
    required this.orders,
    required this.options,
    required this.showsPizza,
    required this.queue,
    required this.tickets,
    required this.memory,
  });

  final int number;
  final List<Order> orders;

  /// The plates for each order, same index as [orders].
  final List<List<PizzaOption>> options;

  /// True: the order is a picture of the pizza. False: ingredient pictures.
  final bool showsPizza;
  final bool queue;
  final bool tickets;
  final bool memory;
}

class LevelManager {
  const LevelManager();
  static const count = 100;
  static final _cache = <int, LevelSpec>{};

  LevelSpec level(int n) => _cache[n] ??= _build(n);

  static Set<Topping> pantry(int level) => {
    for (final t in Topping.values)
      if (t.unlockLevel <= level) t,
  };

  /// The ingredient that becomes available exactly at [level], if any.
  static Topping? newTopping(int level) =>
      Topping.values.where((t) => t.unlockLevel == level && level > 1).firstOrNull;

  static int optionCount(int n) => switch (n) {
    <= 10 => 2,
    <= 35 => 3,
    <= 57 => 4,
    <= 90 => 5,
    _ => 6,
  };

  static List<Twist> twists(int n) => [
    Twist.swap,
    if (n <= 10) Twist.swap,
    if (n >= 13) Twist.shape,
    if (n >= 21) ...[Twist.missing, Twist.extra, Twist.sauce],
    if (n >= 24) Twist.cheese,
    if (n >= 38) Twist.crust,
    if (n >= 40) Twist.size,
  ];

  LevelSpec _build(int n) {
    if (n < 1 || n > count) throw RangeError.range(n, 1, count, 'level');
    final words = _menu[n - 1].split(' ');
    final guests = <Customer>[];
    final orders = <Order>[];
    for (final (i, word) in words.indexed) {
      final parts = word.split('-');
      final recipe = Recipe.parse(parts.first);
      final guest = _guestFor(recipe, n + i * 3, guests);
      guests.add(guest);
      orders.add(
        Order(
          id: 'L$n-${i + 1}',
          customer: guest,
          recipe: recipe,
          excluded: parts.length > 1
              ? Recipe.parse(parts[1]).toppings
              : const {},
        ),
      );
    }
    final tickets = n >= 81;
    return LevelSpec(
      number: n,
      orders: orders,
      options: [
        for (final (i, o) in orders.indexed)
          const PizzaOptionGenerator().generate(
            order: o,
            count: optionCount(n),
            twists: twists(n),
            pantry: pantry(n),
            seed: n * 101 + i * 7,
            lure: tickets && i + 1 < orders.length ? orders[i + 1].recipe : null,
          ),
      ],
      showsPizza: n <= 50,
      queue: n >= 66,
      tickets: tickets,
      memory: n >= 85 && n % 5 == 0,
    );
  }

  /// Someone who likes these toppings, rotating so everybody gets a turn.
  static Customer _guestFor(Recipe r, int turn, List<Customer> taken) {
    final all = Customer.values;
    final line = [
      for (var i = 0; i < all.length; i++) all[(turn + i) % all.length],
    ].where((c) => !taken.contains(c)).take(4);
    int liking(Customer c) => c.likes.intersection(r.allToppings).length;
    return line.reduce((a, b) => liking(b) > liking(a) ? b : a);
  }
}
