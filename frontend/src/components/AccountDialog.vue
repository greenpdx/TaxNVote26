<script setup lang="ts">
// Self-service "change password" dialog for the signed-in account. Self-contained
// (own form state); shown only for account sessions (demo PIN persons have no
// password). Opened from the AppHeader.
import { ref, watch, computed } from 'vue'
import { useSessionStore } from '../stores/session'
import * as api from '../api'

const props = defineProps<{ open: boolean }>()
const emit = defineEmits<{ (e: 'close'): void }>()

const session = useSessionStore()

const current = ref('')
const next = ref('')
const confirm = ref('')
const showCurrent = ref(false)
const showNext = ref(false)
const err = ref<string | null>(null)
const done = ref(false)
const busy = ref(false)

const msg = (e: unknown) => (e instanceof Error ? e.message : String(e))
const canSubmit = computed(() => !!current.value && !!next.value && !!confirm.value && !busy.value)

watch(() => props.open, (o) => { if (o) reset() })
function reset() {
  current.value = ''; next.value = ''; confirm.value = ''
  showCurrent.value = false; showNext.value = false
  err.value = null; done.value = false; busy.value = false
}

async function submit() {
  err.value = null
  if (next.value.length < 8) { err.value = 'New password must be at least 8 characters.'; return }
  if (next.value.length > 128) { err.value = 'New password is too long (max 128).'; return }
  if (next.value !== confirm.value) { err.value = 'New passwords do not match.'; return }
  if (!session.token) { err.value = 'You are not signed in.'; return }
  busy.value = true
  try {
    const res = await api.changePassword(session.token, current.value, next.value)
    // Swap in the re-issued token so this session stays signed in (other
    // sessions are invalidated server-side by the epoch bump).
    if (res?.token) session.setToken(res.token)
    done.value = true
  } catch (e) {
    err.value = msg(e)
  } finally {
    busy.value = false
  }
}
</script>

<template>
  <div v-if="open" class="overlay" @click.self="emit('close')">
    <div class="dialog">
      <h3 class="d-title">Change password</h3>

      <template v-if="!done">
        <p class="d-hint">Signed in as <b>{{ session.name }}</b>.</p>
        <div class="pw-wrap">
          <input class="d-in" v-model="current" :type="showCurrent ? 'text' : 'password'"
                 :maxlength="128" placeholder="Current password" autocomplete="current-password" />
          <button class="eye" type="button" @click="showCurrent = !showCurrent">{{ showCurrent ? '🙈' : '👁' }}</button>
        </div>
        <div class="pw-wrap">
          <input class="d-in" v-model="next" :type="showNext ? 'text' : 'password'"
                 :maxlength="128" placeholder="New password (min 8)" autocomplete="new-password" />
          <button class="eye" type="button" @click="showNext = !showNext">{{ showNext ? '🙈' : '👁' }}</button>
        </div>
        <div class="pw-wrap">
          <input class="d-in" v-model="confirm" :type="showNext ? 'text' : 'password'"
                 :maxlength="128" placeholder="Confirm new password" autocomplete="new-password"
                 @keyup.enter="submit" />
        </div>
        <div v-if="err" class="d-err">{{ err }}</div>
        <div class="d-actions">
          <button class="d-cancel" @click="emit('close')">Cancel</button>
          <button class="d-login" :disabled="!canSubmit" @click="submit">{{ busy ? '…' : 'Update password' }}</button>
        </div>
      </template>

      <template v-else>
        <p class="d-note">✓ Your password has been changed.</p>
        <div class="d-actions">
          <button class="d-login" @click="emit('close')">Done</button>
        </div>
      </template>
    </div>
  </div>
</template>

<style scoped>
.overlay {
  position: fixed; inset: 0; z-index: 100;
  background: rgba(2, 6, 23, 0.7); backdrop-filter: blur(2px);
  display: flex; align-items: center; justify-content: center; padding: 16px;
}
.dialog {
  width: 100%; max-width: 360px; background: #0f172a;
  border: 1px solid #334155; border-radius: 12px; padding: 18px;
  box-shadow: 0 20px 50px rgba(0,0,0,0.5);
}
.d-title { font-size: 18px; color: #f59e0b; margin-bottom: 4px; }
.d-hint { font-size: 12px; color: #64748b; margin-bottom: 12px; }
.d-note { font-size: 13px; color: #34d399; margin: 4px 0 12px; }
.d-in {
  width: 100%; background: #1e293b; border: 1px solid #334155; color: #e2e8f0;
  padding: 10px 12px; border-radius: 8px; font-size: 15px; outline: none; margin-bottom: 8px;
}
.d-in:focus { border-color: #3b82f6; }
.pw-wrap { position: relative; }
.pw-wrap .d-in { padding-right: 40px; }
.eye {
  position: absolute; right: 8px; top: 9px; background: none; border: none;
  cursor: pointer; font-size: 15px; line-height: 1; padding: 2px; opacity: 0.8;
}
.eye:hover { opacity: 1; }
.d-err { color: #f87171; font-size: 13px; margin-bottom: 8px; }
.d-actions { display: flex; gap: 8px; justify-content: flex-end; margin-top: 4px; }
.d-cancel { background: #1e293b; border: 1px solid #334155; color: #94a3b8; padding: 8px 14px; border-radius: 8px; cursor: pointer; }
.d-cancel:hover { background: #334155; color: #e2e8f0; }
.d-login { background: #2563eb; border: 1px solid #2563eb; color: #fff; padding: 8px 16px; border-radius: 8px; font-weight: 600; cursor: pointer; }
.d-login:hover { background: #1d4ed8; }
.d-login:disabled { opacity: 0.5; cursor: not-allowed; }
</style>
