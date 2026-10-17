/// Numbers from the API. Money and maund columns can arrive as JSON numbers
/// or as strings ("5100.00", how Pydantic writes Decimal); a plain `as num`
/// cast threw on the strings and the screen showed "couldn't load".
double? numOrNull(dynamic v) => switch (v) {
      num n => n.toDouble(),
      String s => double.tryParse(s.trim()),
      _ => null,
    };

double numOr(dynamic v, [double fallback = 0]) => numOrNull(v) ?? fallback;
