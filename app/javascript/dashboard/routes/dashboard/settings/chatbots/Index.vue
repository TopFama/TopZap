<script setup>
import { ref, onMounted } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import { useAlert } from 'dashboard/composables';
import ChatbotFlowsAPI from 'dashboard/api/chatbotFlows';
import ChatbotDataTablesAPI from 'dashboard/api/chatbotDataTables';
import ChatbotDatabaseCredentialsAPI from 'dashboard/api/chatbotDatabaseCredentials';

import SettingsLayout from '../SettingsLayout.vue';
import BaseSettingsHeader from '../components/BaseSettingsHeader.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import NewChatbotDialog from './components/NewChatbotDialog.vue';
import DataTableDialog from './components/DataTableDialog.vue';
import DatabaseCredentialDialog from './components/DatabaseCredentialDialog.vue';

const { t } = useI18n();
const router = useRouter();

const flows = ref([]);
const tables = ref([]);
const credentials = ref([]);
const isLoading = ref(true);
const selected = ref(null);
const newDialogRef = ref(null);
const tableDialogRef = ref(null);
const credentialDialogRef = ref(null);
const deleteDialogRef = ref(null);

const STATUS_TONES = {
  published: 'bg-n-teal-3 text-n-teal-11',
  draft: 'bg-n-amber-3 text-n-amber-11',
  paused: 'bg-n-slate-3 text-n-slate-11',
};

const fetchAll = async () => {
  const [flowsResponse, tablesResponse, credentialsResponse] =
    await Promise.all([
      ChatbotFlowsAPI.get(),
      ChatbotDataTablesAPI.get(),
      ChatbotDatabaseCredentialsAPI.get(),
    ]);
  credentials.value = credentialsResponse.data;
  flows.value = flowsResponse.data;
  tables.value = tablesResponse.data;
  isLoading.value = false;
};

const openEditor = flow =>
  router.push({ name: 'chatbots_edit', params: { chatbotId: flow.id } });

const blockCount = flow => Object.keys(flow.graph?.nodes || {}).length;

const togglePause = async flow => {
  try {
    if (flow.status === 'published') await ChatbotFlowsAPI.pause(flow.id);
    else await ChatbotFlowsAPI.publish(flow.id);
    await fetchAll();
  } catch (error) {
    useAlert(error.response?.data?.message || t('CHATBOTS.API.ERROR'));
  }
};

const askDelete = flow => {
  selected.value = flow;
  deleteDialogRef.value.open();
};

// The same confirmation dialog deletes a chatbot or a database connection (which has a host).
const confirmDelete = async () => {
  const api = selected.value.host
    ? ChatbotDatabaseCredentialsAPI
    : ChatbotFlowsAPI;
  await api.delete(selected.value.id);
  deleteDialogRef.value.close();
  useAlert(t('CHATBOTS.API.DELETED'));
  fetchAll();
};

const openTable = table => {
  selected.value = table;
  tableDialogRef.value.open(table);
};

onMounted(fetchAll);
</script>

<template>
  <SettingsLayout
    :is-loading="isLoading"
    :loading-message="t('CHATBOTS.LIST.LOADING')"
  >
    <template #header>
      <BaseSettingsHeader
        :title="t('CHATBOTS.HEADER')"
        :description="t('CHATBOTS.DESCRIPTION')"
      >
        <template #actions>
          <Button
            icon="i-lucide-plus"
            size="sm"
            :label="t('CHATBOTS.LIST.NEW')"
            @click="newDialogRef.open()"
          />
        </template>
      </BaseSettingsHeader>
    </template>
    <template #body>
      <div
        v-if="!flows.length"
        class="flex flex-col items-center gap-3 py-16 text-center rounded-xl border border-dashed border-n-weak"
      >
        <span class="i-lucide-workflow size-10 text-n-slate-10" />
        <p class="text-base font-medium text-n-slate-12 mb-0">
          {{ t('CHATBOTS.LIST.EMPTY_TITLE') }}
        </p>
        <p class="text-sm text-n-slate-11 max-w-md mb-0">
          {{ t('CHATBOTS.LIST.EMPTY_DESCRIPTION') }}
        </p>
        <Button
          icon="i-lucide-plus"
          :label="t('CHATBOTS.LIST.NEW')"
          @click="newDialogRef.open()"
        />
      </div>
      <div v-else class="grid grid-cols-1 gap-4 md:grid-cols-2">
        <div
          v-for="flow in flows"
          :key="flow.id"
          class="flex flex-col gap-4 p-5 rounded-xl border border-n-weak bg-n-solid-2"
        >
          <div class="flex items-start justify-between gap-3">
            <div class="flex items-center gap-3 min-w-0">
              <span
                class="flex items-center justify-center rounded-lg size-10 shrink-0 bg-n-blue-3 text-n-blue-11"
              >
                <span class="i-lucide-workflow size-5" />
              </span>
              <div class="min-w-0">
                <p class="mb-0 text-base font-medium truncate text-n-slate-12">
                  {{ flow.name }}
                </p>
                <p class="mb-0 text-sm truncate text-n-slate-11">
                  {{ flow.description || t('CHATBOTS.LIST.NO_DESCRIPTION') }}
                </p>
              </div>
            </div>
            <span
              class="px-2 py-0.5 text-xs font-medium rounded-md shrink-0"
              :class="STATUS_TONES[flow.status]"
            >
              {{ t(`CHATBOTS.STATUS.${flow.status.toUpperCase()}`) }}
            </span>
          </div>
          <div class="flex flex-col gap-2 text-sm text-n-slate-11">
            <div class="flex items-center gap-2">
              <span class="i-lucide-inbox size-4" />
              <span class="truncate">
                {{ flow.inbox_name || t('CHATBOTS.LIST.NO_INBOX') }}
              </span>
            </div>
            <div class="flex items-center gap-2">
              <span
                class="size-4"
                :class="
                  flow.native_menu ? 'i-lucide-list' : 'i-lucide-keyboard'
                "
              />
              <span>
                {{
                  flow.native_menu
                    ? t('CHATBOTS.REPLY_MODE.NATIVE_SHORT')
                    : t('CHATBOTS.REPLY_MODE.TEXT_SHORT')
                }}
              </span>
            </div>
            <div class="flex items-center gap-2">
              <span class="i-lucide-blocks size-4" />
              <span>
                {{ t('CHATBOTS.LIST.BLOCKS', { n: blockCount(flow) }) }}
              </span>
            </div>
          </div>
          <div class="flex items-center gap-2 pt-3 border-t border-n-weak">
            <Button
              size="sm"
              icon="i-lucide-pencil"
              :label="t('CHATBOTS.LIST.EDIT')"
              @click="openEditor(flow)"
            />
            <Button
              size="sm"
              variant="faded"
              color="slate"
              :icon="
                flow.status === 'published' ? 'i-lucide-pause' : 'i-lucide-play'
              "
              :label="
                flow.status === 'published'
                  ? t('CHATBOTS.LIST.PAUSE')
                  : t('CHATBOTS.LIST.ACTIVATE')
              "
              @click="togglePause(flow)"
            />
            <Button
              size="sm"
              variant="ghost"
              color="ruby"
              icon="i-lucide-trash-2"
              class="ltr:ml-auto rtl:mr-auto"
              @click="askDelete(flow)"
            />
          </div>
        </div>
      </div>

      <div class="flex items-center justify-between mt-10 mb-3">
        <div>
          <p class="mb-0 text-base font-medium text-n-slate-12">
            {{ t('CHATBOTS.TABLES.TITLE') }}
          </p>
          <p class="mb-0 text-sm text-n-slate-11">
            {{ t('CHATBOTS.TABLES.DESCRIPTION') }}
          </p>
        </div>
        <Button
          size="sm"
          variant="faded"
          color="slate"
          icon="i-lucide-plus"
          class="shrink-0"
          :label="t('CHATBOTS.TABLES.NEW')"
          @click="openTable(null)"
        />
      </div>
      <div
        class="flex flex-col divide-y divide-n-weak rounded-xl border border-n-weak"
      >
        <p
          v-if="!tables.length"
          class="px-4 py-6 mb-0 text-sm text-center text-n-slate-11"
        >
          {{ t('CHATBOTS.TABLES.EMPTY') }}
        </p>
        <div
          v-for="table in tables"
          :key="table.id"
          class="flex items-center justify-between gap-3 px-4 py-3"
        >
          <div class="flex items-center gap-3 min-w-0">
            <span class="i-lucide-table-2 size-5 text-n-slate-11" />
            <div class="min-w-0">
              <p class="mb-0 text-sm font-medium text-n-slate-12">
                {{ table.name }}
              </p>
              <p class="mb-0 text-xs truncate text-n-slate-11">
                {{
                  t('CHATBOTS.TABLES.SUMMARY', {
                    rows: table.rows.length,
                    columns: table.columns.join(', '),
                  })
                }}
              </p>
            </div>
          </div>
          <Button
            size="sm"
            variant="faded"
            color="slate"
            icon="i-lucide-pencil"
            class="shrink-0"
            :label="t('CHATBOTS.LIST.EDIT')"
            @click="openTable(table)"
          />
        </div>
      </div>

      <div class="flex items-center justify-between gap-3 mt-10 mb-3">
        <div>
          <p class="mb-0 text-base font-medium text-n-slate-12">
            {{ t('CHATBOTS.DATABASE.TITLE') }}
          </p>
          <p class="mb-0 text-sm text-n-slate-11">
            {{ t('CHATBOTS.DATABASE.DESCRIPTION') }}
          </p>
        </div>
        <Button
          size="sm"
          variant="faded"
          color="slate"
          icon="i-lucide-plus"
          class="shrink-0"
          :label="t('CHATBOTS.DATABASE.NEW')"
          @click="credentialDialogRef.open(null)"
        />
      </div>
      <div
        class="flex flex-col divide-y divide-n-weak rounded-xl border border-n-weak"
      >
        <p
          v-if="!credentials.length"
          class="px-4 py-6 mb-0 text-sm text-center text-n-slate-11"
        >
          {{ t('CHATBOTS.DATABASE.EMPTY') }}
        </p>
        <div
          v-for="credential in credentials"
          :key="credential.id"
          class="flex items-center justify-between gap-3 px-4 py-3"
        >
          <div class="flex items-center gap-3 min-w-0">
            <span class="i-lucide-database size-5 shrink-0 text-n-slate-11" />
            <div class="min-w-0">
              <p class="mb-0 text-sm font-medium text-n-slate-12">
                {{ credential.name }}
              </p>
              <p class="mb-0 text-xs truncate text-n-slate-11">
                {{
                  t('CHATBOTS.DATABASE.SUMMARY', {
                    host: credential.host,
                    port: credential.port,
                    database: credential.database,
                    ssl: credential.ssl_mode,
                  })
                }}
              </p>
            </div>
          </div>
          <div class="flex items-center gap-1 shrink-0">
            <Button
              size="sm"
              variant="faded"
              color="slate"
              icon="i-lucide-pencil"
              :label="t('CHATBOTS.LIST.EDIT')"
              @click="credentialDialogRef.open(credential)"
            />
            <Button
              size="sm"
              variant="ghost"
              color="ruby"
              icon="i-lucide-trash-2"
              @click="askDelete(credential)"
            />
          </div>
        </div>
      </div>
    </template>
  </SettingsLayout>

  <DatabaseCredentialDialog ref="credentialDialogRef" @saved="fetchAll" />

  <NewChatbotDialog ref="newDialogRef" :tables="tables" @created="openEditor" />
  <DataTableDialog ref="tableDialogRef" @saved="fetchAll" />
  <Dialog
    ref="deleteDialogRef"
    type="alert"
    :title="
      t(
        selected?.host
          ? 'CHATBOTS.DATABASE.DELETE_TITLE'
          : 'CHATBOTS.DELETE.TITLE',
        {
          name: selected?.name,
        }
      )
    "
    :description="
      t(
        selected?.host
          ? 'CHATBOTS.DATABASE.DELETE_DESCRIPTION'
          : 'CHATBOTS.DELETE.DESCRIPTION'
      )
    "
    :confirm-button-label="t('CHATBOTS.DELETE.CONFIRM')"
    @confirm="confirmDelete"
  />
</template>
