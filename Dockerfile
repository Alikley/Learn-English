# ============================================================
# Flex English (Learn-English) — English 1.0.3.0
# ایمیج کانتینری برای اجرا با kiri (جایگزین سبک و سریع Docker)
#
# ساخت (با kiri — بدون نیاز به Docker Desktop):
#   kiri build -t learn-english:1.0.3.0 .
#   یا: docker --context kiri build -t learn-english:1.0.3.0 .
#   یا از طریق compose (پیشنهادی — همه‌چیز خودکار):
#   kiri compose up -d --build
#
# نکته: kiri با همان Dockerfile و Docker Engine API کار می‌کند؛
# یعنی این فایل روی Docker Desktop هم (اگر بود) کار می‌کرد —
# فقط این‌بار روی موتور سبکِ kiri اجرا می‌شود.
# ============================================================

# syntax=docker/dockerfile:1

FROM node:22-bookworm-slim@sha256:bb1bfa8eeb0ecbb463fc52f1b689d147b73f53cc57ab6cf0d22eb27504e27070 AS base
WORKDIR /app
ENV NEXT_TELEMETRY_DISABLED=1
# Prisma needs OpenSSL during install and generation to select the correct engine.
RUN apt-get update \
    && apt-get install -y --no-install-recommends openssl ca-certificates \
    && rm -rf /var/lib/apt/lists/*

########## مرحلهٔ ۱ — نصب وابستگی‌ها ##########
FROM base AS deps
# Use the lockfile when available for reproducible dependency installs.
COPY package.json package-lock.json* ./
COPY prisma/schema.prisma ./prisma/schema.prisma
RUN --mount=type=cache,target=/root/.npm,sharing=locked \
    npm install --no-audit --no-fund \
    --prefer-offline \
    --fetch-retries=10 \
    --fetch-retry-mintimeout=20000 \
    --fetch-retry-maxtimeout=120000 \
    --fetch-timeout=600000

########## مرحلهٔ ۲ — بیلد Next.js ##########
FROM base AS builder
WORKDIR /app
ENV NEXT_TELEMETRY_DISABLED=1
COPY --from=deps /app/node_modules ./node_modules
COPY . .
# ۱) کلاینت Prisma تولید شود (ژنراتور داخل node_modules)
# ۲) next build — با output: "standalone" پوشهٔ .next/standalone ساخته می‌شود
#    فایل .env داخل کانتینر کپی شده و Next خودش موقع بیلد می‌خواندش
#    (برای مقداردهی NEXT_PUBLIC_* مثل Sentry و OneSignal)
RUN npx prisma generate && npm run build

########## مرحلهٔ ۳ — ایمیج نهایی (اجرای سبک) ##########
FROM base AS runner
WORKDIR /app
ENV NODE_ENV=production \
    NEXT_TELEMETRY_DISABLED=1 \
    HOSTNAME=0.0.0.0 \
    PORT=3000

# خروجی standalone (سرور Next + node_modules ردیابی‌شده)
COPY --from=builder /app/.next/standalone ./
# فایل‌های استاتیک و پابلیک
COPY --from=builder /app/.next/static ./.next/static
COPY --from=builder /app/public ./public
# کلاینت تولیدشدهٔ Prisma (برای اطمینان، صریح کپی می‌شود)
COPY --from=builder /app/node_modules/.prisma ./node_modules/.prisma
COPY --from=builder /app/node_modules/@prisma ./node_modules/@prisma
# اسکیمای Prisma برای migrate/studio داخل کانتینر
COPY --from=builder /app/prisma ./prisma

EXPOSE 3000

# سلامت اپ — همان روت پایش (/api/uptime/health) که برای
# UptimeRobot هم استفاده می‌شود؛ 200 = سرور + دیتابیس سالم
HEALTHCHECK --interval=30s --timeout=5s --start-period=25s --retries=3 \
    CMD node -e "fetch('http://127.0.0.1:3000/api/uptime/health').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"

CMD ["node", "server.js"]
