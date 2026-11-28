module BookMetadata
  # Raised by a provider when it could not answer (network failure, rate limit,
  # server error). Distinct from "no match", which providers signal with nil.
  # Callers can treat this as retryable.
  class Unavailable < StandardError; end
end
