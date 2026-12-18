part of 'consumer_screen.dart';

class PhoneScreen extends StatefulWidget {
  const PhoneScreen({super.key});
  @override
  State<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends State<PhoneScreen> {
  final phone = TextEditingController(text: '+7'),
      code = TextEditingController();
  String? sentPhone;
  bool busy = false;
  int seconds = 0;
  Timer? timer;
  @override
  void dispose() {
    phone.dispose();
    code.dispose();
    timer?.cancel();
    super.dispose();
  }

  Future<void> send() async {
    final number = phone.text.replaceAll(RegExp(r'[\s()\-]'), '');
    if (!RegExp(r'^\+7[67]\d{9}$').hasMatch(number)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a Kazakhstan mobile number: +7 7xx xxx xxxx'),
        ),
      );
      return;
    }
    setState(() => busy = true);
    await action(context, () async {
      await Backend.instance.db.auth.signInWithOtp(phone: number);
      if (!mounted) return;
      setState(() {
        sentPhone = number;
        seconds = 60;
      });
      timer?.cancel();
      timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) {
          t.cancel();
          return;
        }
        setState(() => seconds--);
        if (seconds <= 0) t.cancel();
      });
    });
    if (mounted) setState(() => busy = false);
  }

  Future<void> verify() async {
    if (!RegExp(r'^\d{6}$').hasMatch(code.text.trim())) return;
    setState(() => busy = true);
    await action(context, () async {
      await Backend.instance.db.auth.verifyOTP(
        phone: sentPhone!,
        token: code.text.trim(),
        type: OtpType.sms,
      );
      await Backend.instance.load();
      if (mounted) Navigator.pop(context);
    });
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: ListView(
      padding: const EdgeInsets.all(28),
      children: [
        const Text(
          'A taste of something new.',
          style: TextStyle(fontSize: 36, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 20),
        Text(
          sentPhone == null
              ? 'Sign in or create an account with your Kazakhstan phone number.'
              : 'Enter the 6-digit code sent to $sentPhone',
        ),
        const SizedBox(height: 24),
        TextField(
          controller: phone,
          enabled: sentPhone == null,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumber],
          decoration: const InputDecoration(labelText: 'Mobile number'),
        ),
        if (sentPhone != null) ...[
          const SizedBox(height: 16),
          TextField(
            controller: code,
            keyboardType: TextInputType.number,
            maxLength: 6,
            autofillHints: const [AutofillHints.oneTimeCode],
            decoration: const InputDecoration(labelText: 'SMS code'),
          ),
        ],
        const SizedBox(height: 20),
        FilledButton(
          onPressed: busy
              ? null
              : sentPhone == null
              ? send
              : verify,
          child: Text(
            busy
                ? 'Please wait…'
                : sentPhone == null
                ? 'Send code'
                : 'Verify & continue',
          ),
        ),
        if (sentPhone != null) ...[
          TextButton(
            onPressed: busy || seconds > 0 ? null : send,
            child: Text(seconds > 0 ? 'Resend in ${seconds}s' : 'Resend code'),
          ),
          TextButton(
            onPressed: busy
                ? null
                : () => setState(() {
                    sentPhone = null;
                    code.clear();
                  }),
            child: const Text('Change number'),
          ),
        ],
        const SizedBox(height: 16),
        if (sentPhone == null)
          TextButton(
            onPressed: busy ? null : email,
            child: const Text('Continue with email'),
          ),
      ],
    ),
  );
  Future<void> email() async {
    String address = '', password = '';
    final join = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Email access'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                keyboardType: TextInputType.emailAddress,
                onChanged: (s) => address = s.trim(),
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 12),
              TextField(
                obscureText: true,
                onChanged: (s) => password = s,
                decoration: const InputDecoration(labelText: 'Password'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Register'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Sign in'),
          ),
        ],
      ),
    );
    if (join == null || !mounted) return;
    setState(() => busy = true);
    await action(context, () async {
      final auth = b.db.auth;
      final result = join
          ? await auth.signUp(email: address, password: password)
          : await auth.signInWithPassword(email: address, password: password);
      if (!mounted) return;
      if (result.session == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Confirm your email, then sign in.')),
        );
      } else {
        Navigator.pop(context);
      }
    });
    if (mounted) setState(() => busy = false);
  }
}
