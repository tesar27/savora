part of 'consumer_screen.dart';

class Account extends StatefulWidget {
  const Account({super.key});
  @override
  State<Account> createState() => _AccountState();
}

class _AccountState extends State<Account> {
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: b,
    builder: (context, _) {
      final redeemed = b.bookings.where((r) => r['status'] == 'redeemed');
      final savings = redeemed.fold<int>(
        0,
        (sum, r) => sum + ((r['deals']?['saving_kzt'] as int?) ?? 0),
      );
      return SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Profile', style: titleStyle.copyWith(fontSize: 30)),
            const SizedBox(height: 22),
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: yellow,
                  radius: 32,
                  child: Icon(
                    Icons.person_outline_rounded,
                    size: 36,
                    color: ink,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    b.name.isEmpty
                        ? b.user?.email ?? b.user?.phone ?? 'Welcome to idealapp'
                        : b.name,
                    style: titleStyle,
                  ),
                ),
                if (b.user != null)
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: edit,
                  ),
              ],
            ),
            const SizedBox(height: 22),
            if (b.user == null)
              FilledButton(
                onPressed: () => requireAccount(context),
                child: const Text('Sign in or join'),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  pill('$savings ₸ estimated savings'),
                  pill('${redeemed.length} visits', yellow),
                  pill('${b.favorites.length} favorites', yellow),
                ],
              ),
            const SizedBox(height: 22),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              tileColor: yellow,
              title: const Text('Membership', style: titleStyle),
              subtitle: Text(
                b.membership == null
                    ? 'Free pilot · No renewal'
                    : '${b.membership!["status"]} · until ${b.membership!["expires_at"].substring(0, 10)}',
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.loyalty_outlined),
              title: const Text('Loyalty cards'),
              trailing: const Icon(Icons.chevron_right),
              onTap: loyalty,
            ),
            ListTile(
              leading: const Icon(Icons.location_city),
              title: Text(b.city),
              onTap: () => cities(context),
            ),
            const ExpansionTile(
              title: Text('How do deals work?'),
              children: [
                ListTile(
                  title: Text(
                    'Book a deal, arrange a table separately, show staff before ordering and swipe before payment. Each deal can be redeemed once every 30 days.',
                  ),
                ),
              ],
            ),
            if (b.user != null) ...[
              TextButton(
                onPressed: () => action(context, () => b.db.auth.signOut()),
                child: const Text('Sign out'),
              ),
              if (const bool.fromEnvironment('ENABLE_ACCOUNT_DELETION'))
                TextButton(
                  onPressed: deleteAccount,
                  child: const Text('Delete account'),
                ),
            ],
          ],
        ),
      );
    },
  );
  Future<void> edit() async {
    var value = b.name;
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit profile'),
        content: TextFormField(
          initialValue: value,
          maxLength: 80,
          onChanged: (v) => value = v,
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx, value.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != null && mounted) {
      await action(context, () async {
        await b.db.from('profiles').upsert({
          'user_id': b.user!.id,
          'display_name': result,
          'city': b.city,
        });
        await b.load();
      });
    }
  }

  Future<void> deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete your account?'),
        content: const Text(
          'Your profile, saved restaurants, bookings and loyalty stamps will be permanently deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep account'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete account'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await action(context, () async {
      await b.db.functions.invoke('delete-account');
      await b.db.auth.signOut(scope: SignOutScope.local);
      await b.load();
    });
  }

  Future<void> loyalty() async {
    if (!await requireAccount(context) || !mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const LoyaltyScreen()),
    );
  }
}

class LoyaltyScreen extends StatefulWidget {
  const LoyaltyScreen({super.key});
  @override
  State<LoyaltyScreen> createState() => _LoyaltyScreenState();
}

class _LoyaltyScreenState extends State<LoyaltyScreen> {
  final code = TextEditingController();
  bool redeem = false, busy = false;
  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Backend.instance,
    builder: (_, _) => Scaffold(
      appBar: AppBar(title: const Text('Loyalty rewards')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Every visit counts.',
            style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          const Text(
            'At participating pilot venues, collect 5 stamps for a complimentary coffee. Ask staff for a one-time visit code after a qualifying order. One stamp every 12 hours.',
          ),
          for (final c in Backend.instance.loyalty)
            Card(
              child: ListTile(
                leading: const Icon(Icons.loyalty, color: green),
                title: Text(c['venues']?['name'] ?? 'Restaurant unavailable'),
                subtitle: Text(
                  '${c['stamps']} / 5 stamps · ${c['rewards_redeemed']} rewards redeemed',
                ),
              ),
            ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Scan restaurant QR'),
            onPressed: () async {
              bool scanned = false;
              final value = await Navigator.push<String>(
                context,
                MaterialPageRoute(
                  builder: (ctx) => Scaffold(
                    appBar: AppBar(title: const Text('Scan code')),
                    body: MobileScanner(
                      onDetect: (capture) {
                        final v = capture.barcodes.firstOrNull?.rawValue;
                        if (!scanned &&
                            v != null &&
                            RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(v)) {
                          scanned = true;
                          Navigator.pop(ctx, v);
                        }
                      },
                    ),
                  ),
                ),
              );
              if (mounted && value != null) code.text = value;
            },
          ),
          TextField(
            controller: code,
            decoration: const InputDecoration(
              labelText: 'Staff-issued one-time code',
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Redeem a coffee reward'),
            subtitle: const Text('Uses 5 stamps and a fresh staff code'),
            value: redeem,
            onChanged: busy ? null : (v) => setState(() => redeem = v),
          ),
          FilledButton(
            onPressed: busy
                ? null
                : () async {
                    setState(() => busy = true);
                    await action(context, () async {
                      await Backend.instance.db.rpc(
                        'claim_loyalty',
                        params: {
                          'code_input': code.text.trim(),
                          'redeem_reward': redeem,
                        },
                      );
                      await Backend.instance.load();
                      code.clear();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              redeem ? 'Reward redeemed!' : 'Stamp collected!',
                            ),
                          ),
                        );
                      }
                    });
                    if (mounted) setState(() => busy = false);
                  },
            child: Text(redeem ? 'Redeem reward' : 'Collect stamp'),
          ),
        ],
      ),
    ),
  );
}
