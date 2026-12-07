//Gestión de errores
//sealed have two result, Success and Failure
sealed class Result<T> {
  const Result();
}

class Success<T> extends Result<T> {
  final T value;
  const Success(this.value); //optiona data
}

class Failure<T> extends Result<T> {
  final String errorMessage;
  const Failure(this.errorMessage);
}