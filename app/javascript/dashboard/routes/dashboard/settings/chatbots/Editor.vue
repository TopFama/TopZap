<script setup>
import { ref, computed, watch, provide, onMounted, nextTick } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRoute, useRouter } from 'vue-router';
import { useAlert } from 'dashboard/composables';
import { useMapGetter, useStore } from 'dashboard/composables/store';
import ChatbotFlowsAPI from 'dashboard/api/chatbotFlows';
import ChatbotDataTablesAPI from 'dashboard/api/chatbotDataTables';
import ChatbotDatabaseCredentialsAPI from 'dashboard/api/chatbotDatabaseCredentials';
import {
  BLOCK_TYPES,
  blockEdges,
  createBlock,
  newBlockId,
} from './helpers/blocks';

import Button from 'dashboard/components-next/button/Button.vue';
import FlowCanvas from './components/FlowCanvas.vue';
import BlockEditor from './components/BlockEditor.vue';
import PhonePreview from './components/PhonePreview.vue';
import InboxPicker from './components/InboxPicker.vue';
import TimingFields from './components/TimingFields.vue';

const { t } = useI18n();
const route = useRoute();
const router = useRouter();
const store = useStore();
const inboxes = useMapGetter('inboxes/getInboxes');

const flow = ref(null);
const tables = ref([]);
const credentials = ref([]);
const tab = ref('flow');
const selectedId = ref('');
const isTesting = ref(false);
const isSaving = ref(false);
const isDirty = ref(false);

const STATUS_TONES = {
  published: 'bg-n-teal-3 text-n-teal-11',
  draft: 'bg-n-amber-3 text-n-amber-11',
  paused: 'bg-n-slate-3 text-n-slate-11',
};

const graph = computed(() => flow.value.graph);
const selectedInbox = computed(() =>
  inboxes.value.find(inbox => inbox.id === flow.value.inbox_id)
);
const nativeMenu = computed(() => {
  const mode = flow.value.settings.reply_mode;
  if (mode !== 'auto') return mode === 'native_menu';
  return selectedInbox.value?.channel_type === 'Channel::Whatsapp';
});

// Same checks the server runs on publish, shown next to each block while editing.
const problems = computed(() => {
  const result = {};
  const add = (id, key) => {
    result[id] = [...(result[id] || []), t(`CHATBOTS.PROBLEMS.${key}`)];
  };
  Object.entries(graph.value.nodes).forEach(([id, block]) => {
    const needsText =
      'text' in block &&
      block.type !== 'db_query' &&
      !(block.type === 'message' && (block.link || block.contact));
    if (needsText && !block.text?.trim()) add(id, 'TEXT');
    if (blockEdges(block).some(edge => !graph.value.nodes[edge.target]))
      add(id, 'TARGET');
    if (block.type === 'menu') {
      if (!block.options.length) add(id, 'OPTIONS');
      if (block.options.some(option => !option.label.trim()))
        add(id, 'OPTION_LABEL');
    }
    if ('variable' in block && block.type !== 'webhook' && !block.variable)
      add(id, 'VARIABLE');
    if ('table_id' in block && !block.table_id) add(id, 'TABLE');
    if (block.type === 'webhook' && !block.url.startsWith('https://'))
      add(id, 'URL');
    if (block.type === 'db_query') {
      if (!block.credential_id) add(id, 'CREDENTIAL');
      if (!/^\s*(select|with)\b/i.test(block.sql)) add(id, 'SQL');
      if (!block.list_template.trim()) add(id, 'ROW_TEMPLATE');
    }
  });
  return result;
});
const problemCount = computed(() => Object.keys(problems.value).length);

const addBlock = type => {
  const id = newBlockId();
  graph.value.nodes[id] = createBlock(
    type,
    t(`CHATBOTS.BLOCKS.${type.toUpperCase()}.NAME`)
  );
  return id;
};
provide('chatbotAddBlock', addBlock);

const addAndSelect = type => {
  selectedId.value = addBlock(type);
  isTesting.value = false;
};

const select = id => {
  selectedId.value = id;
  isTesting.value = false;
};

const removeSelected = () => {
  delete graph.value.nodes[selectedId.value];
  selectedId.value = '';
};

const payload = () => ({
  chatbot_flow: {
    name: flow.value.name,
    inbox_id: flow.value.inbox_id || null,
    graph: flow.value.graph,
    settings: flow.value.settings,
  },
});

const apply = data => {
  flow.value = data;
  nextTick(() => {
    isDirty.value = false;
  });
};

const run = async (action, successKey) => {
  isSaving.value = true;
  try {
    await ChatbotFlowsAPI.update(flow.value.id, payload());
    const { data } = await action();
    apply(data);
    useAlert(t(successKey));
  } catch (error) {
    useAlert(error.response?.data?.message || t('CHATBOTS.API.ERROR'));
  } finally {
    isSaving.value = false;
  }
};

const save = () =>
  run(() => ChatbotFlowsAPI.show(flow.value.id), 'CHATBOTS.API.SAVED');
const publish = () =>
  run(() => ChatbotFlowsAPI.publish(flow.value.id), 'CHATBOTS.API.PUBLISHED');

const goBack = () => router.push({ name: 'chatbots_list' });

onMounted(async () => {
  store.dispatch('inboxes/get');
  store.dispatch('teams/get');
  store.dispatch('agents/get');
  store.dispatch('labels/get');
  const [flowResponse, tablesResponse, credentialsResponse] = await Promise.all(
    [
      ChatbotFlowsAPI.show(route.params.chatbotId),
      ChatbotDataTablesAPI.get(),
      ChatbotDatabaseCredentialsAPI.get(),
    ]
  );
  tables.value = tablesResponse.data;
  credentials.value = credentialsResponse.data;
  apply(flowResponse.data);
  // On phones the block editor opens full screen, so nothing is preselected there.
  if (window.matchMedia('(min-width: 768px)').matches)
    selectedId.value = flowResponse.data.graph.start;
  watch(
    flow,
    () => {
      isDirty.value = true;
    },
    { deep: true }
  );
});
</script>

<template>
  <div v-if="flow" class="flex flex-col w-full h-full bg-n-surface-1">
    <header
      class="flex flex-wrap items-center justify-between gap-3 px-4 py-3 border-b border-n-weak"
    >
      <div class="flex items-center flex-1 min-w-0 gap-3 md:flex-none">
        <Button
          size="sm"
          variant="ghost"
          color="slate"
          icon="i-lucide-arrow-left"
          @click="goBack"
        />
        <input
          v-model="flow.name"
          class="px-2 py-1 text-base font-medium bg-transparent border-0 rounded-md outline-none flex-1 min-w-0 md:flex-none md:w-72 text-n-slate-12 !mb-0 hover:bg-n-alpha-2 focus:bg-n-alpha-2"
        />
        <span
          class="px-2 py-0.5 text-xs font-medium rounded-md shrink-0"
          :class="STATUS_TONES[flow.status]"
        >
          {{ t(`CHATBOTS.STATUS.${flow.status.toUpperCase()}`) }}
        </span>
        <span v-if="isDirty" class="text-xs text-n-slate-11 shrink-0">
          {{ t('CHATBOTS.EDITOR.UNSAVED') }}
        </span>
      </div>

      <div class="flex items-center gap-1 p-1 rounded-lg bg-n-alpha-2">
        <button
          v-for="item in ['flow', 'settings']"
          :key="item"
          type="button"
          class="flex items-center gap-1.5 px-3 py-1.5 text-sm rounded-md"
          :class="
            tab === item
              ? 'bg-n-solid-1 text-n-slate-12 shadow-sm font-medium'
              : 'text-n-slate-11'
          "
          @click="tab = item"
        >
          <span
            class="size-4"
            :class="
              item === 'flow' ? 'i-lucide-workflow' : 'i-lucide-settings-2'
            "
          />
          {{ t(`CHATBOTS.EDITOR.TAB_${item.toUpperCase()}`) }}
        </button>
      </div>

      <div class="flex items-center gap-2">
        <span
          v-if="problemCount"
          class="flex items-center gap-1.5 text-xs text-n-amber-11"
        >
          <span class="i-lucide-triangle-alert size-4" />
          {{ t('CHATBOTS.EDITOR.PROBLEMS', { n: problemCount }, problemCount) }}
        </span>
        <Button
          size="sm"
          variant="faded"
          color="slate"
          icon="i-lucide-smartphone"
          :label="t('CHATBOTS.EDITOR.TEST')"
          @click="isTesting = !isTesting"
        />
        <Button
          size="sm"
          variant="faded"
          color="slate"
          icon="i-lucide-save"
          :is-loading="isSaving"
          :label="t('CHATBOTS.EDITOR.SAVE')"
          @click="save"
        />
        <Button
          size="sm"
          icon="i-lucide-rocket"
          :disabled="isSaving || !!problemCount"
          :label="t('CHATBOTS.EDITOR.PUBLISH')"
          @click="publish"
        />
      </div>
    </header>

    <div class="flex flex-col flex-1 min-h-0 md:flex-row">
      <template v-if="tab === 'flow'">
        <aside
          class="flex gap-1 p-2 overflow-x-auto border-b md:flex-col md:p-3 md:overflow-y-auto md:border-b-0 md:border-r md:w-52 shrink-0 border-n-weak"
        >
          <span
            class="self-center px-1 text-xs font-medium md:self-auto md:pb-1 whitespace-nowrap text-n-slate-11"
          >
            {{ t('CHATBOTS.EDITOR.ADD_BLOCK') }}
          </span>
          <button
            v-for="(meta, type) in BLOCK_TYPES"
            :key="type"
            type="button"
            class="flex items-center gap-2 px-2 py-1.5 md:py-2 text-sm rounded-lg text-start whitespace-nowrap md:whitespace-normal md:leading-tight shrink-0 text-n-slate-12 hover:bg-n-alpha-2"
            @click="addAndSelect(type)"
          >
            <span
              class="flex items-center justify-center rounded-md size-7 shrink-0"
              :class="meta.tone"
            >
              <span class="size-4" :class="meta.icon" />
            </span>
            {{ t(`CHATBOTS.BLOCKS.${type.toUpperCase()}.NAME`) }}
          </button>
        </aside>

        <main class="flex-1 min-w-0 min-h-0">
          <FlowCanvas
            :graph="graph"
            :selected-id="selectedId"
            :problems="problems"
            @select="select"
          />
        </main>

        <aside
          v-if="isTesting || graph.nodes[selectedId]"
          class="fixed inset-0 z-40 w-full md:static md:z-auto md:w-96 md:border-l shrink-0 border-n-weak bg-n-solid-1"
        >
          <PhonePreview
            v-if="isTesting"
            :graph="graph"
            :tables="tables"
            :native-menu="nativeMenu"
            :bot-name="flow.name"
            :unrecognized-message="flow.settings.unrecognized_message"
            @visit="selectedId = $event || selectedId"
            @close="isTesting = false"
          />
          <BlockEditor
            v-else
            :key="selectedId"
            v-model:block="graph.nodes[selectedId]"
            :graph="graph"
            :block-id="selectedId"
            :tables="tables"
            :credentials="credentials"
            :native-menu="nativeMenu"
            :problems="problems[selectedId] || []"
            @set-start="graph.start = selectedId"
            @remove="removeSelected"
            @close="selectedId = ''"
          />
        </aside>
      </template>

      <div v-else class="flex-1 overflow-y-auto">
        <div class="flex flex-col max-w-3xl gap-8 p-6 mx-auto">
          <section class="flex flex-col gap-3">
            <h3 class="mb-0 text-base font-medium text-n-slate-12">
              {{ t('CHATBOTS.SETTINGS.INBOX_TITLE') }}
            </h3>
            <InboxPicker
              v-model="flow.inbox_id"
              v-model:reply-mode="flow.settings.reply_mode"
              :inboxes="inboxes"
            />
          </section>
          <section class="flex flex-col gap-3">
            <h3 class="mb-0 text-base font-medium text-n-slate-12">
              {{ t('CHATBOTS.SETTINGS.TIMING_TITLE') }}
            </h3>
            <TimingFields v-model="flow.settings" show-advanced />
          </section>
        </div>
      </div>
    </div>
  </div>
</template>
