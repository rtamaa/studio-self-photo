FROM php:8.3-fpm

ENV TZ=Asia/Jakarta
ENV COMPOSER_MEMORY_LIMIT=-1

# Paket sistem yang dibutuhkan Laravel
RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    unzip \
    libicu-dev \
    libzip-dev \
    libxml2-dev \
    libpng-dev \
    libjpeg62-turbo-dev \
    libfreetype6-dev \
    libonig-dev \
    && rm -rf /var/lib/apt/lists/*

# Konfigurasi ekstensi gambar
RUN docker-php-ext-configure gd \
    --with-freetype \
    --with-jpeg

# Ekstensi PHP untuk Laravel dan MariaDB
RUN docker-php-ext-install -j$(nproc) \
    bcmath \
    exif \
    gd \
    intl \
    mbstring \
    pcntl \
    pdo_mysql \
    soap \
    zip

# Composer dari image resmi
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /var/www/html

# Konfigurasi PHP lama
COPY ./local.ini /usr/local/etc/php/conf.d/local.ini

# Jangan gunakan docker-entrypoint.sh lama.
# Jangan jalankan migrasi atau key:generate otomatis.

EXPOSE 9000

CMD ["php-fpm"]