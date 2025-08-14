
class Either<L, R> {
  final L? left;
  final R? right;
  final bool isLeft;

  Either._(this.left, this.right, this.isLeft);

  factory Either.left(L left) => Either._(left, null, true);

  factory Either.right(R right) => Either._(null, right, false);

  T when<T>({required T Function(L) left, required T Function(R) right}) {
    if (isLeft) {
      return left(left as L);
    } else {
      return right(right as R);
    }
  }

  @override
  String toString() {
    return 'Either{left: $left, right: $right}';
  }
}