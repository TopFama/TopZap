<script setup>
import { ref, computed, onMounted } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useMapGetter, useStore } from 'dashboard/composables/store';
import ChatbotFlowsAPI from 'dashboard/api/chatbotFlows';
import ChatbotDataTablesAPI from 'dashboard/api/chatbotDataTables';
import { TEMPLATES, STORES_TABLE } from '../helpers/templates';

import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import InboxPicker from './InboxPicker.vue';
import TimingFields from './TimingFields.vue';

const props = defineProps({
  tables: { type: Array, default: () => [] },
});
const emit = defineEmits(['created']);

const { t } = useI18n();
const store = useStore();
const inboxes = useMapGetter('inboxes/getInboxes');

const dialogRef = ref(null);
const step = ref(1);
const isSaving = ref(false);
const name = ref('');
const templateId = ref('laura_evolution');
const inboxId = ref('');
const settings = ref({});

const template = computed(() =>
  TEMPLATES.find(item => item.id === templateId.value)
);
const canContinue = computed(() => step.value !== 1 || name.value.trim());

const selectTemplate = id => {
  templateId.value = id;
  settings.value = {
    reply_mode: 'auto',
    menu_timeout_minutes: 30,
    inactivity_minutes: 30,
    ...template.value.settings,
  };
};

const open = () => {
  step.value = 1;
  name.value = '';
  inboxId.value = '';
  selectTemplate('laura_evolution');
  dialogRef.value.open();
};

const storesTableId = async () => {
  const existing = props.tables.find(table => table.name === STORES_TABLE.name);
  if (existing) return existing.id;
  const { data } = await ChatbotDataTablesAPI.create({
    chatbot_data_table: STORES_TABLE,
  });
  return data.id;
};

const create = async () => {
  isSaving.value = true;
  try {
    const tableId = template.value.needsStoresTable
      ? await storesTableId()
      : '';
    const { data } = await ChatbotFlowsAPI.create({
      chatbot_flow: {
        name: name.value.trim(),
        inbox_id: inboxId.value || null,
        graph: template.value.graph(tableId),
        settings: settings.value,
      },
    });
    dialogRef.value.close();
    emit('created', data);
  } catch (error) {
    useAlert(error.response?.data?.message || t('CHATBOTS.API.ERROR'));
  } finally {
    isSaving.value = false;
  }
};

const next = () => {
  if (step.value < 3) step.value += 1;
  else create();
};

onMounted(() => store.dispatch('inboxes/get'));
defineExpose({ open });
</script>

<template>
  <Dialog
    ref="dialogRef"
    width="2xl"
    :title="t('CHATBOTS.NEW.TITLE')"
    :description="t(`CHATBOTS.NEW.STEP_${step}_DESCRIPTION`)"
    :show-cancel-button="false"
    :show-confirm-button="false"
  >
    <div class="flex items-center gap-2">
      <template v-for="index in 3" :key="index">
        <span
          class="flex items-center justify-center text-xs font-medium rounded-full size-6"
          :class="
            index <= step
              ? 'bg-n-brand text-white'
              : 'bg-n-slate-3 text-n-slate-11'
          "
        >
          {{ index }}
        </span>
        <span
          class="text-sm whitespace-nowrap"
          :class="
            index === step
              ? 'text-n-slate-12 font-medium'
              : 'text-n-slate-11 hidden sm:inline'
          "
        >
          {{ t(`CHATBOTS.NEW.STEP_${index}`) }}
        </span>
        <span v-if="index < 3" class="flex-1 h-px bg-n-weak" />
      </template>
    </div>

    <div v-if="step === 1" class="flex flex-col gap-4">
      <Input
        v-model="name"
        :label="t('CHATBOTS.NEW.NAME_LABEL')"
        :placeholder="t('CHATBOTS.NEW.NAME_PLACEHOLDER')"
      />
      <div class="flex flex-col gap-2">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('CHATBOTS.NEW.TEMPLATE_LABEL') }}
        </span>
        <button
          v-for="item in TEMPLATES"
          :key="item.id"
          type="button"
          class="flex items-start gap-3 p-3 text-start rounded-xl border"
          :class="
            item.id === templateId
              ? 'border-n-brand bg-n-blue-2'
              : 'border-n-weak hover:border-n-slate-6'
          "
          @click="selectTemplate(item.id)"
        >
          <span class="mt-0.5 size-5 text-n-slate-11" :class="item.icon" />
          <span class="flex flex-col">
            <span class="text-sm font-medium text-n-slate-12">
              {{ t(`CHATBOTS.TEMPLATES.${item.id.toUpperCase()}.NAME`) }}
            </span>
            <span class="text-sm text-n-slate-11">
              {{ t(`CHATBOTS.TEMPLATES.${item.id.toUpperCase()}.DESCRIPTION`) }}
            </span>
          </span>
        </button>
      </div>
    </div>

    <InboxPicker
      v-else-if="step === 2"
      v-model="inboxId"
      v-model:reply-mode="settings.reply_mode"
      :inboxes="inboxes"
    />

    <TimingFields v-else v-model="settings" />

    <template #footer>
      <div class="flex items-center justify-between w-full gap-3">
        <Button
          type="button"
          variant="faded"
          color="slate"
          :label="
            step === 1 ? t('CHATBOTS.NEW.CANCEL') : t('CHATBOTS.NEW.BACK')
          "
          @click="step === 1 ? dialogRef.close() : (step -= 1)"
        />
        <Button
          type="button"
          :disabled="!canContinue"
          :is-loading="isSaving"
          :label="
            step === 3 ? t('CHATBOTS.NEW.CREATE') : t('CHATBOTS.NEW.NEXT')
          "
          @click="next"
        />
      </div>
    </template>
  </Dialog>
</template>
