type RetryOptions = {
  retries: number;
  shouldRetry: (error: unknown) => boolean;
  signal?: AbortSignal;
};

export async function withRetries<T>(
  operation: () => Promise<T>,
  options: RetryOptions
): Promise<T> {
  let lastError: unknown;

  for (let attempt = 0; attempt <= options.retries; attempt += 1) {
    if (options.signal?.aborted) {
      throw options.signal.reason ?? new DOMException("The operation was aborted.", "AbortError");
    }

    try {
      return await operation();
    } catch (error) {
      lastError = error;

      if (options.signal?.aborted || attempt === options.retries || !options.shouldRetry(error)) {
        throw error;
      }

      await wait((attempt + 1) * 300, options.signal);
    }
  }

  throw lastError;
}

function wait(milliseconds: number, signal?: AbortSignal): Promise<void> {
  return new Promise((resolve) => {
    const timeoutID = setTimeout(() => {
      cleanup();
      resolve();
    }, milliseconds);

    const abort = () => {
      cleanup();
      resolve();
    };

    const cleanup = () => {
      clearTimeout(timeoutID);
      signal?.removeEventListener("abort", abort);
    };

    signal?.addEventListener("abort", abort, { once: true });
  });
}
