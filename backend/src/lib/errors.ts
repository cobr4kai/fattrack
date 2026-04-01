export class AppError extends Error {
  readonly statusCode: number;
  readonly expose: boolean;

  constructor(message: string, statusCode = 500, expose = false) {
    super(message);
    this.statusCode = statusCode;
    this.expose = expose;
  }
}

export class BadRequestError extends AppError {
  constructor(message: string) {
    super(message, 400, true);
  }
}

export class ForbiddenError extends AppError {
  constructor(message: string) {
    super(message, 403, true);
  }
}

export class UpstreamServiceError extends AppError {
  constructor(message: string) {
    super(message, 502, true);
  }
}
