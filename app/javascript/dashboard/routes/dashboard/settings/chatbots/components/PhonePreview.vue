<script setup>
import { ref, nextTick, onMounted } from 'vue';
import { useI18n } from 'vue-i18n';
import { ChatbotSimulator } from '../helpers/simulator';
import Button from 'dashboard/components-next/button/Button.vue';

const props = defineProps({
  graph: { type: Object, required: true },
  tables: { type: Array, default: () => [] },
  nativeMenu: { type: Boolean, default: false },
  botName: { type: String, default: '' },
  unrecognizedMessage: { type: String, default: '' },
});
const emit = defineEmits(['close', 'visit']);

const { t } = useI18n();
const messages = ref([]);
const draft = ref('');
const listRef = ref(null);
let simulator = null;

// WhatsApp formatting (*bold*, _italic_) rendered as spans, never as HTML.
const formatParts = text =>
  String(text)
    .split(/(\*[^*\n]+\*|_[^_\n]+_)/g)
    .filter(Boolean)
    .map(part => {
      if (/^\*[^*]+\*$/.test(part))
        return { text: part.slice(1, -1), bold: true };
      if (/^_[^_]+_$/.test(part))
        return { text: part.slice(1, -1), italic: true };
      return { text: part };
    });

const sync = () => {
  messages.value = [...simulator.messages];
  emit('visit', simulator.currentId);
  nextTick(() => {
    if (listRef.value) listRef.value.scrollTop = listRef.value.scrollHeight;
  });
};

const restart = () => {
  simulator = new ChatbotSimulator({
    graph: props.graph,
    tables: props.tables,
    nativeMenu: props.nativeMenu,
    contactName: t('CHATBOTS.PREVIEW.CONTACT_NAME'),
    labels: {
      back: t('CHATBOTS.PREVIEW.BACK'),
      typeNumber: t('CHATBOTS.PREVIEW.TYPE_NUMBER'),
      unrecognized: props.unrecognizedMessage,
      webhook: t('CHATBOTS.PREVIEW.WEBHOOK'),
      dbQuery: t('CHATBOTS.PREVIEW.DB_QUERY'),
      handoff: t('CHATBOTS.PREVIEW.HANDOFF'),
      finished: t('CHATBOTS.PREVIEW.FINISHED'),
      missingBlock: t('CHATBOTS.PREVIEW.MISSING_BLOCK'),
    },
  });
  simulator.send(t('CHATBOTS.PREVIEW.FIRST_MESSAGE'));
  sync();
};

const send = text => {
  if (!text.trim()) return;
  simulator.send(text);
  draft.value = '';
  sync();
};

onMounted(restart);
</script>

<template>
  <div class="flex flex-col h-full">
    <div
      class="flex items-center justify-between gap-2 px-4 py-3 border-b border-n-weak"
    >
      <div class="flex flex-col">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CHATBOTS.PREVIEW.TITLE') }}
        </span>
        <span class="text-xs text-n-slate-11">
          {{
            nativeMenu
              ? t('CHATBOTS.PREVIEW.MODE_NATIVE')
              : t('CHATBOTS.PREVIEW.MODE_TEXT')
          }}
        </span>
      </div>
      <div class="flex items-center gap-1">
        <Button
          size="xs"
          variant="faded"
          color="slate"
          icon="i-lucide-rotate-ccw"
          :label="t('CHATBOTS.PREVIEW.RESTART')"
          @click="restart"
        />
        <Button
          size="xs"
          variant="ghost"
          color="slate"
          icon="i-lucide-x"
          @click="emit('close')"
        />
      </div>
    </div>

    <div class="flex justify-center flex-1 min-h-0 p-4 bg-n-surface-2">
      <div
        class="flex flex-col w-full h-full max-w-xs overflow-hidden border-4 shadow-lg rounded-3xl border-n-slate-12 bg-n-teal-2"
      >
        <div class="flex items-center gap-2 px-3 py-2 text-white bg-n-teal-11">
          <span
            class="flex items-center justify-center rounded-full size-8 bg-n-teal-9"
          >
            <span class="i-lucide-bot size-4" />
          </span>
          <div class="flex flex-col">
            <span class="text-sm font-medium">{{ botName }}</span>
            <span class="text-xs opacity-80">
              {{ t('CHATBOTS.PREVIEW.ONLINE') }}
            </span>
          </div>
        </div>

        <div
          ref="listRef"
          class="flex flex-col flex-1 gap-2 p-3 overflow-y-auto"
        >
          <template v-for="(message, index) in messages" :key="index">
            <p
              v-if="message.from === 'system'"
              class="self-center px-2 py-1 mb-0 text-xs text-center rounded-md bg-n-amber-3 text-n-amber-11"
            >
              {{ message.text }}
            </p>
            <div
              v-else
              class="flex flex-col gap-1.5 max-w-[85%] px-2.5 py-1.5 text-sm rounded-lg shadow-sm text-n-slate-12"
              :class="
                message.from === 'customer'
                  ? 'self-end bg-n-teal-4'
                  : 'self-start bg-n-solid-1'
              "
            >
              <span class="break-words whitespace-pre-line">
                <span
                  v-for="(part, partIndex) in formatParts(message.text)"
                  :key="partIndex"
                  :class="{ 'font-semibold': part.bold, italic: part.italic }"
                  >{{ part.text }}</span
                >
              </span>
              <div
                v-if="message.options"
                class="flex flex-col pt-1 border-t border-n-weak"
              >
                <span
                  class="flex items-center justify-center gap-1.5 py-1 text-xs font-medium text-n-blue-11"
                >
                  <span class="i-lucide-list size-3.5" />
                  {{ t('CHATBOTS.PREVIEW.SEE_OPTIONS') }}
                </span>
                <button
                  v-for="option in message.options"
                  :key="option.key"
                  type="button"
                  class="px-2 py-1.5 text-sm text-start border-t border-n-weak text-n-slate-12 hover:bg-n-alpha-2"
                  @click="send(option.key)"
                >
                  {{ option.label }}
                </button>
              </div>
            </div>
          </template>
        </div>

        <form
          class="flex items-center gap-2 p-2 bg-n-solid-1"
          @submit.prevent="send(draft)"
        >
          <input
            v-model="draft"
            class="flex-1 px-3 py-1.5 text-sm rounded-full border-0 outline outline-1 outline-n-weak bg-n-surface-1 text-n-slate-12 !mb-0"
            :placeholder="t('CHATBOTS.PREVIEW.INPUT_PLACEHOLDER')"
          />
          <Button type="submit" size="sm" icon="i-lucide-send" />
        </form>
      </div>
    </div>
  </div>
</template>
