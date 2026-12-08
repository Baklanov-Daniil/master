<template>
  <header>
    <h1>Нобелевские премии</h1>
    <p>Лабораторная работа №5. Кеширование (PWA)</p>
    <div v-if="!isOnline" style="background: #ff6b6b; color: white; padding: 10px; margin-top: 10px;">
      Нет соединения. Показаны кешированные данные.
    </div>
  </header>

  <nav>
    <router-link to="/">Премии</router-link>
    <router-link to="/laureates">Лауреаты</router-link>
  </nav>

  <main>
    <router-view />
  </main>

  <footer>
    <p>Выполнил: Бакланов Даниил МО-241</p>
  </footer>
</template>

<script setup lang="ts">
import { ref, onMounted, onUnmounted } from 'vue';

const isOnline = ref(navigator.onLine);

function updateStatus() {
  isOnline.value = navigator.onLine;
}

onMounted(() => {
  window.addEventListener('online', updateStatus);
  window.addEventListener('offline', updateStatus);
});

onUnmounted(() => {
  window.removeEventListener('online', updateStatus);
  window.removeEventListener('offline', updateStatus);
});
</script>