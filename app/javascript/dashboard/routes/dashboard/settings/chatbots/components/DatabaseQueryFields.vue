<script setup>
import { ref, computed } from 'vue';
import { useI18n } from 'vue-i18n';
import ChatbotDatabaseCredentialsAPI from 'dashboard/api/chatbotDatabaseCredentials';
import {
  COLUMN_FORMATS,
  sqlPlaceholders,
  numericColumns,
  buildMessage,
} from '../helpers/dbQuery';
import { FIELD_CLASS, LABEL_CLASS, HELP_CLASS } from '../helpers/styles';

import Button from 'dashboard/components-next/button/Button.vue';

defineProps({
  credentials: { type: Array, default: () => [] },
  variables: { type: Array, default: () => [] },
});

const block = defineModel('block', { type: Object, required: true });

const { t } = useI18n();
const sampleValues = ref({});
const rows = ref([]);
const error = ref('');
const isRunning = ref(false);
const hasRun = ref(false);

const CHIP_CLASS =
  'px-1.5 py-0.5 text-xs rounded-md bg-n-alpha-2 text-n-slate-12 hover:bg-n-alpha-3';
const CODE_CLASS = `${FIELD_CLASS} !h-auto font-mono`;

const placeholders = computed(() => sqlPlaceholders(block.value.sql));
const summaryNames = computed(() => [
  'quantidade',
  ...numericColumns(rows.value).map(column => `soma.${column}`),
]);
const preview = computed(() => buildMessage(block.value, rows.value));

const insert = (field, name) => {
  block.value[field] = `${block.value[field] || ''}{{${name}}}`;
};

const run = async () => {
  isRunning.value = true;
  error.value = '';
  try {
    const { data } = await ChatbotDatabaseCredentialsAPI.runQuery(
      block.value.credential_id,
      block.value.sql,
      sampleValues.value
    );
    rows.value = data.rows;
    block.value.columns = data.columns;
    hasRun.value = true;
  } catch (requestError) {
    error.value =
      requestError.response?.data?.message || t('CHATBOTS.API.ERROR');
  } finally {
    isRunning.value = false;
  }
};
</script>

<template>
  <label class="flex flex-col gap-1.5">
    <span :class="LABEL_CLASS">{{ t('CHATBOTS.DB_QUERY.CREDENTIAL') }}</span>
    <select v-model="block.credential_id" :class="FIELD_CLASS">
      <option value="" disabled>
        {{ t('CHATBOTS.DB_QUERY.CREDENTIAL_PLACEHOLDER') }}
      </option>
      <option
        v-for="credential in credentials"
        :key="credential.id"
        :value="credential.id"
      >
        {{ credential.name }}
      </option>
    </select>
    <span :class="HELP_CLASS">{{
      t('CHATBOTS.DB_QUERY.CREDENTIAL_HELP')
    }}</span>
  </label>

  <div class="flex flex-col gap-1.5">
    <span :class="LABEL_CLASS">{{ t('CHATBOTS.DB_QUERY.SQL') }}</span>
    <textarea
      v-model="block.sql"
      rows="8"
      spellcheck="false"
      :class="CODE_CLASS"
      :placeholder="t('CHATBOTS.DB_QUERY.SQL_PLACEHOLDER')"
    />
    <div class="flex flex-wrap items-center gap-1">
      <span :class="HELP_CLASS">{{
        t('CHATBOTS.DB_QUERY.INSERT_ANSWER')
      }}</span>
      <button
        v-for="name in variables"
        :key="name"
        type="button"
        :class="CHIP_CLASS"
        @click="insert('sql', name)"
      >
        {{ name }}
      </button>
    </div>
    <span :class="HELP_CLASS">{{ t('CHATBOTS.DB_QUERY.SQL_HELP') }}</span>
  </div>

  <div class="flex flex-col gap-3 p-3 rounded-lg border border-n-weak">
    <span :class="LABEL_CLASS">{{ t('CHATBOTS.DB_QUERY.TEST_TITLE') }}</span>
    <label
      v-for="name in placeholders"
      :key="name"
      class="flex items-center gap-2"
    >
      <span class="w-24 text-xs truncate shrink-0 text-n-slate-11">
        {{ name }}
      </span>
      <input
        v-model="sampleValues[name]"
        :class="FIELD_CLASS"
        :placeholder="t('CHATBOTS.DB_QUERY.SAMPLE_PLACEHOLDER')"
      />
    </label>
    <div>
      <Button
        size="sm"
        variant="faded"
        color="slate"
        icon="i-lucide-play"
        :is-loading="isRunning"
        :disabled="!block.credential_id || !block.sql.trim()"
        :label="t('CHATBOTS.DB_QUERY.RUN')"
        @click="run"
      />
    </div>
    <p
      v-if="error"
      class="flex items-start gap-2 p-3 mb-0 text-xs rounded-lg bg-n-ruby-2 text-n-ruby-11"
    >
      <span class="i-lucide-circle-x size-4 shrink-0" />
      {{ error }}
    </p>
    <p v-else-if="hasRun" class="mb-0 text-xs text-n-teal-11">
      {{ t('CHATBOTS.DB_QUERY.RUN_RESULT', { n: rows.length }, rows.length) }}
    </p>
  </div>

  <div v-if="block.columns.length" class="flex flex-col gap-2">
    <span :class="LABEL_CLASS">{{ t('CHATBOTS.DB_QUERY.COLUMNS') }}</span>
    <span :class="HELP_CLASS">{{ t('CHATBOTS.DB_QUERY.COLUMNS_HELP') }}</span>
    <div
      v-for="column in block.columns"
      :key="column"
      class="flex items-center gap-2"
    >
      <button
        type="button"
        class="flex items-center flex-1 min-w-0 gap-1.5 px-2 py-2 text-sm rounded-lg text-start bg-n-alpha-2 text-n-slate-12 hover:bg-n-alpha-3"
        @click="insert('list_template', column)"
      >
        <span class="i-lucide-plus size-3.5 shrink-0 text-n-slate-11" />
        <span class="truncate">{{ column }}</span>
      </button>
      <select
        v-model="block.column_formats[column]"
        :class="FIELD_CLASS"
        class="!w-32 shrink-0"
      >
        <option v-for="format in COLUMN_FORMATS" :key="format" :value="format">
          {{ t(`CHATBOTS.DB_QUERY.FORMATS.${format.toUpperCase()}`) }}
        </option>
      </select>
    </div>
  </div>

  <div class="flex flex-col gap-1.5">
    <span :class="LABEL_CLASS">{{ t('CHATBOTS.DB_QUERY.INTRO') }}</span>
    <textarea
      v-model="block.text"
      rows="3"
      class="!h-auto"
      :class="[FIELD_CLASS]"
    />
  </div>

  <div class="flex flex-col gap-1.5">
    <span :class="LABEL_CLASS">{{ t('CHATBOTS.DB_QUERY.ROW') }}</span>
    <textarea
      v-model="block.list_template"
      rows="4"
      class="!h-auto"
      :class="[FIELD_CLASS]"
    />
    <div class="flex flex-wrap items-center gap-1">
      <span :class="HELP_CLASS">{{ t('CHATBOTS.FIELDS.INSERT') }}</span>
      <button
        v-for="name in ['numero', ...block.columns]"
        :key="name"
        type="button"
        :class="CHIP_CLASS"
        @click="insert('list_template', name)"
      >
        {{ name }}
      </button>
    </div>
    <span :class="HELP_CLASS">{{ t('CHATBOTS.DB_QUERY.ROW_HELP') }}</span>
  </div>

  <div class="flex flex-col gap-1.5">
    <span :class="LABEL_CLASS">{{ t('CHATBOTS.DB_QUERY.FOOTER') }}</span>
    <textarea
      v-model="block.footer"
      rows="3"
      class="!h-auto"
      :class="[FIELD_CLASS]"
    />
    <div class="flex flex-wrap items-center gap-1">
      <span :class="HELP_CLASS">{{ t('CHATBOTS.FIELDS.INSERT') }}</span>
      <button
        v-for="name in summaryNames"
        :key="name"
        type="button"
        :class="CHIP_CLASS"
        @click="insert('footer', name)"
      >
        {{ name }}
      </button>
    </div>
  </div>

  <label class="flex flex-col gap-1.5">
    <span :class="LABEL_CLASS">{{ t('CHATBOTS.FIELDS.NOT_FOUND_TEXT') }}</span>
    <textarea
      v-model="block.not_found_text"
      rows="3"
      class="!h-auto"
      :class="[FIELD_CLASS]"
    />
  </label>

  <div v-if="hasRun && !error" class="flex flex-col gap-1.5">
    <span :class="LABEL_CLASS">{{ t('CHATBOTS.DB_QUERY.PREVIEW') }}</span>
    <p
      class="p-3 mb-0 text-sm whitespace-pre-line rounded-lg bg-n-teal-2 text-n-slate-12"
    >
      {{ preview }}
    </p>
  </div>
</template>
