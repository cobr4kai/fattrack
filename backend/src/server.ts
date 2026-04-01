import { buildApp } from "./app.js";
import { env } from "./config.js";

const app = await buildApp();

try {
  await app.listen({
    host: env.HOST,
    port: env.PORT
  });
} catch (error) {
  app.log.error(error, "failed to start backend");
  process.exit(1);
}
