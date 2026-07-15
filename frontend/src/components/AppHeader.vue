<script setup lang="ts">
// Shared top bar for both the landing page and the budget tool: brand,
// admin-configurable subtitles, and the login/logout widget. Pages drop
// page-specific rows (e.g. the tool's tabs) into the default slot.
import { ref, computed, onMounted } from 'vue'
import { useSessionStore } from '../stores/session'
import { getPublicConfig } from '../api'
import AccountDialog from './AccountDialog.vue'

defineEmits<{ (e: 'login'): void }>()
const session = useSessionStore()

// Admin-configurable header subtitles (fetched publicly; defaults until loaded).
const subtitle1 = ref('Your Tax Dollar, Your Voice')
const subtitle2 = ref('')
// When set by an admin, subtitle_2 is rendered as a hyperlink: its TEXT is
// subtitle_2 and its target is subtitle_2_url.
const subtitle2IsUrl = ref(false)
const subtitle2UrlRaw = ref('')
onMounted(async () => {
  try {
    const cfg = await getPublicConfig()
    subtitle1.value = cfg.subtitle_1
    subtitle2.value = cfg.subtitle_2
    subtitle2IsUrl.value = cfg.subtitle_2_is_url === 'true'
    subtitle2UrlRaw.value = cfg.subtitle_2_url
  } catch { /* keep defaults if the config endpoint is unreachable */ }
})

const showAccount = ref(false)

// Only render subtitle_2 as a link when the admin opted in AND subtitle_2_url is
// a real http(s) URL. This blocks dangerous schemes (javascript:, data:) that
// would otherwise execute in a visitor's browser via the bound href.
const subtitle2Href = computed(() => {
  if (!subtitle2IsUrl.value) return null
  try {
    const u = new URL(subtitle2UrlRaw.value)
    return u.protocol === 'http:' || u.protocol === 'https:' ? u.href : null
  } catch {
    return null
  }
})
</script>

<template>
  <header class="header">
    <div class="header-top">
      <div class="title-group">
        <RouterLink to="/" class="title-link"><h1 class="title">Tax N Vote</h1></RouterLink>
        <div class="subtitle-row">
          <span class="subtitle">{{ subtitle1 }}</span>
          <a v-if="subtitle2 && subtitle2Href" class="subtitle subtitle-2 subtitle-link"
             :href="subtitle2Href" target="_blank" rel="noopener noreferrer">{{ subtitle2 }}</a>
          <span v-else-if="subtitle2" class="subtitle subtitle-2">{{ subtitle2 }}</span>
        </div>
      </div>
      <div class="id-widget">
        <template v-if="session.isIdentified">
          <span class="id-who">👤 {{ session.name }}</span>
          <button v-if="session.isAccount" class="abtn" @click="showAccount = true">Change password</button>
          <button class="abtn" @click="session.logout()">Logout</button>
        </template>
        <button v-else class="abtn login" @click="$emit('login')">Login</button>
      </div>
    </div>
    <slot />
    <AccountDialog :open="showAccount" @close="showAccount = false" />
  </header>
</template>

<style scoped>
/* subtitle_2 rendered as a link (admin opt-in): keep the subtitle look but make
   it clearly clickable. Colour inherits from the global .subtitle style. */
.subtitle-link { text-decoration: underline; cursor: pointer; }
.subtitle-link:hover { opacity: 0.85; }
</style>
