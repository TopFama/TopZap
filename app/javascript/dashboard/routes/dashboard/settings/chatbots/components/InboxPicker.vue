<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';

const props = defineProps({
  inboxes: { type: Array, default: () => [] },
});

const inboxId = defineModel({ type: [Number, String], default: '' });
const replyMode = defineModel('replyMode', { type: String, default: 'auto' });

const { t } = useI18n();

const CHANNELS = {
  'Channel::Whatsapp': { icon: 'i-lucide-message-circle', key: 'WHATSAPP' },
  'Channel::Api': { icon: 'i-lucide-plug', key: 'API' },
  'Channel::WebWidget': { icon: 'i-lucide-globe', key: 'WEBSITE' },
};
const channel = inbox =>
  CHANNELS[inbox.channel_type] || { icon: 'i-lucide-inbox', key: 'OTHER' };

const selectedInbox = computed(() =>
  props.inboxes.find(inbox => inbox.id === inboxId.value)
);
const supportsNativeMenu = computed(
  () => selectedInbox.value?.channel_type === 'Channel::Whatsapp'
);

const REPLY_MODES = [
  { value: 'auto', icon: 'i-lucide-sparkles' },
  { value: 'native_menu', icon: 'i-lucide-list' },
  { value: 'numbered_text', icon: 'i-lucide-keyboard' },
];
</script>

<template>
  <div class="flex flex-col gap-5">
    <div class="flex flex-col gap-2">
      <span class="text-sm font-medium text-n-slate-12">
        {{ t('CHATBOTS.INBOX.LABEL') }}
      </span>
      <span class="text-sm text-n-slate-11">
        {{ t('CHATBOTS.INBOX.HELP') }}
      </span>
      <div
        class="grid grid-cols-1 gap-2 overflow-y-auto sm:grid-cols-2 max-h-56"
      >
        <button
          v-for="inbox in inboxes"
          :key="inbox.id"
          type="button"
          class="flex items-center gap-3 p-3 text-start rounded-xl border"
          :class="
            inbox.id === inboxId
              ? 'border-n-brand bg-n-blue-2'
              : 'border-n-weak hover:border-n-slate-6'
          "
          @click="inboxId = inbox.id"
        >
          <span
            class="flex items-center justify-center rounded-lg size-9 shrink-0 bg-n-teal-3 text-n-teal-11"
          >
            <span class="size-5" :class="channel(inbox).icon" />
          </span>
          <span class="flex flex-col min-w-0">
            <span class="text-sm font-medium truncate text-n-slate-12">
              {{ inbox.name }}
            </span>
            <span class="text-xs truncate text-n-slate-11">
              {{ t(`CHATBOTS.INBOX.CHANNEL.${channel(inbox).key}`) }}
              <template v-if="inbox.phone_number">
                · {{ inbox.phone_number }}
              </template>
            </span>
          </span>
          <span
            v-if="inbox.id === inboxId"
            class="i-lucide-circle-check size-5 text-n-brand ltr:ml-auto rtl:mr-auto shrink-0"
          />
        </button>
      </div>
      <p v-if="!inboxes.length" class="mb-0 text-sm text-n-slate-11">
        {{ t('CHATBOTS.INBOX.EMPTY') }}
      </p>
    </div>

    <div class="flex flex-col gap-2">
      <span class="text-sm font-medium text-n-slate-12">
        {{ t('CHATBOTS.REPLY_MODE.LABEL') }}
      </span>
      <div class="grid grid-cols-1 gap-2 sm:grid-cols-3">
        <button
          v-for="mode in REPLY_MODES"
          :key="mode.value"
          type="button"
          class="flex flex-col gap-1 p-3 text-start rounded-xl border"
          :class="
            mode.value === replyMode
              ? 'border-n-brand bg-n-blue-2'
              : 'border-n-weak hover:border-n-slate-6'
          "
          @click="replyMode = mode.value"
        >
          <span class="flex items-center gap-2">
            <span class="size-4 text-n-slate-11" :class="mode.icon" />
            <span class="text-sm font-medium text-n-slate-12">
              {{ t(`CHATBOTS.REPLY_MODE.${mode.value.toUpperCase()}.NAME`) }}
            </span>
          </span>
          <span class="text-xs text-n-slate-11">
            {{ t(`CHATBOTS.REPLY_MODE.${mode.value.toUpperCase()}.HELP`) }}
          </span>
        </button>
      </div>
      <p
        v-if="
          replyMode === 'native_menu' && selectedInbox && !supportsNativeMenu
        "
        class="flex items-center gap-2 mb-0 text-sm text-n-amber-11"
      >
        <span class="i-lucide-triangle-alert size-4 shrink-0" />
        {{ t('CHATBOTS.REPLY_MODE.NATIVE_WARNING') }}
      </p>
    </div>
  </div>
</template>
