import 'dotenv/config'
import { defineConfig, env } from 'prisma/config';

export default defineConfig({
  schema: 'prisma/schema.prisma',
  migrations: {
    path: 'prisma/migrations'
  },
  datasource: {
    // Production : MIGRATE_DATABASE_URL (syntaxe TLS propre à la CLI Prisma : sslmode=require&sslcert=<CA>&sslaccept=strict),
    // sinon DATABASE_URL (développement, VM actuelle).
    url: process.env.MIGRATE_DATABASE_URL ?? env('DATABASE_URL'),
  },
});