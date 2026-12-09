<script setup>
import { useI18n } from 'vue-i18n';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';

defineProps({
  showAdvanced: { type: Boolean, default: false },
});

const settings = defineModel({ type: Object, required: true });
const { t } = useI18n();

const NUMBER_CLASS =
  'w-20 px-2 py-1.5 text-sm text-center rounded-lg border-0 outline outline-1 outline-n-weak bg-n-surface-1 text-n-slate-12 !mb-0 focus:outline-n-brand';
</script>

<template>
  <div class="flex flex-col gap-5">
    <div class="flex flex-col gap-3 p-4 rounded-xl border border-n-weak">
      <div class="flex items-center gap-2">
        <span class="i-lucide-timer-off size-4 text-n-slate-11" />
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CHATBOTS.TIMING.INACTIVITY_TITLE') }}
        </span>
      </div>
      <div class="flex flex-wrap items-center gap-2 text-sm text-n-slate-12">
        <span>{{ t('CHATBOTS.TIMING.INACTIVITY_BEFORE') }}</span>
        <input
          v-model.number="settings.inactivity_minutes"
          type="number"
          min="1"
          :class="NUMBER_CLASS"
        />
        <span>{{ t('CHATBOTS.TIMING.INACTIVITY_AFTER') }}</span>
      </div>
      <TextArea
        v-model="settings.inactivity_message"
        :max-length="1000"
        auto-height
        :placeholder="t('CHATBOTS.TIMING.INACTIVITY_PLACEHOLDER')"
      />
    </div>

    <div class="flex flex-col gap-3 p-4 rounded-xl border border-n-weak">
      <div class="flex items-center gap-2">
        <span class="i-lucide-rotate-ccw size-4 text-n-slate-11" />
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CHATBOTS.TIMING.MENU_TITLE') }}
        </span>
      </div>
      <div class="flex flex-wrap items-center gap-2 text-sm text-n-slate-12">
        <span>{{ t('CHATBOTS.TIMING.MENU_BEFORE') }}</span>
        <input
          v-model.number="settings.menu_timeout_minutes"
          type="number"
          min="1"
          :class="NUMBER_CLASS"
        />
        <span>{{ t('CHATBOTS.TIMING.MENU_AFTER') }}</span>
      </div>
    </div>

    <div
      v-if="showAdvanced"
      class="flex flex-col gap-3 p-4 rounded-xl border border-n-weak"
    >
      <div class="flex items-center gap-2">
        <span class="i-lucide-message-circle-question size-4 text-n-slate-11" />
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CHATBOTS.TIMING.UNRECOGNIZED_TITLE') }}
        </span>
      </div>
      <TextArea
        v-model="settings.unrecognized_message"
        :max-length="1000"
        auto-height
      />
      <div class="flex flex-wrap items-center gap-2 text-sm text-n-slate-12">
        <span>{{ t('CHATBOTS.TIMING.COOLDOWN_BEFORE') }}</span>
        <input
          v-model.number="settings.unrecognized_cooldown_minutes"
          type="number"
          min="0"
          :class="NUMBER_CLASS"
        />
        <span>{{ t('CHATBOTS.TIMING.COOLDOWN_AFTER') }}</span>
      </div>
      <div class="flex flex-wrap items-center gap-2 text-sm text-n-slate-12">
        <span>{{ t('CHATBOTS.TIMING.DELAY_BEFORE') }}</span>
        <input
          v-model.number="settings.reply_delay_ms"
          type="number"
          min="0"
          step="100"
          :class="NUMBER_CLASS"
        />
        <span>{{ t('CHATBOTS.TIMING.DELAY_AFTER') }}</span>
      </div>
    </div>
  </div>
</template>
