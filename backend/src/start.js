// An explicit entry point also works under PM2's ESM loader, which changes argv.
import { startServer } from "./server.js";

startServer();
