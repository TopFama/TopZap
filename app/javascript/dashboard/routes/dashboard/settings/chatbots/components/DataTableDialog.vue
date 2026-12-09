<script setup>
import { ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import ChatbotDataTablesAPI from 'dashboard/api/chatbotDataTables';

import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';

const emit = defineEmits(['saved']);
const { t } = useI18n();

const dialogRef = ref(null);
const tableId = ref(null);
const name = ref('');
const columns = ref([]);
const rows = ref([]);
const isSaving = ref(false);

const CELL_CLASS =
  'w-full min-w-28 px-2 py-1.5 text-sm rounded-md border-0 outline outline-1 outline-n-weak bg-n-surface-1 text-n-slate-12 !mb-0 focus:outline-n-brand';

const open = table => {
  tableId.value = table?.id || null;
  name.value = table?.name || '';
  columns.value = [...(table?.columns || ['codigo', 'nome'])];
  rows.value = (table?.rows || []).map(row => ({ ...row }));
  dialogRef.value.open();
};

const renameColumn = (index, newName) => {
  const oldName = columns.value[index];
  columns.value[index] = newName;
  rows.value.forEach(row => {
    row[newName] = row[oldName];
    delete row[oldName];
  });
};

const removeColumn = index => {
  const [removed] = columns.value.splice(index, 1);
  rows.value.forEach(row => delete row[removed]);
};

const addColumn = () =>
  columns.value.push(
    t('CHATBOTS.TABLES.NEW_COLUMN', { n: columns.value.length + 1 })
  );

const save = async () => {
  isSaving.value = true;
  const payload = {
    chatbot_data_table: {
      name: name.value.trim(),
      columns: columns.value,
      rows: rows.value,
    },
  };
  try {
    if (tableId.value)
      await ChatbotDataTablesAPI.update(tableId.value, payload);
    else await ChatbotDataTablesAPI.create(payload);
    dialogRef.value.close();
    emit('saved');
  } catch (error) {
    useAlert(error.response?.data?.message || t('CHATBOTS.API.ERROR'));
  } finally {
    isSaving.value = false;
  }
};

defineExpose({ open });
</script>

<template>
  <Dialog
    ref="dialogRef"
    width="4xl"
    type="edit"
    :title="t('CHATBOTS.TABLES.EDIT_TITLE')"
    :description="t('CHATBOTS.TABLES.EDIT_DESCRIPTION')"
    :confirm-button-label="t('CHATBOTS.TABLES.SAVE')"
    :is-loading="isSaving"
    :disable-confirm-button="!name.trim()"
    @confirm="save"
  >
    <Input
      v-model="name"
      :label="t('CHATBOTS.TABLES.NAME_LABEL')"
      :placeholder="t('CHATBOTS.TABLES.NAME_PLACEHOLDER')"
    />
    <div class="overflow-auto rounded-xl border border-n-weak max-h-80">
      <table class="w-full text-sm">
        <thead class="sticky top-0 bg-n-solid-2">
          <tr>
            <th
              v-for="(column, index) in columns"
              :key="index"
              class="p-2 font-medium text-start min-w-36"
            >
              <div class="flex items-center gap-1">
                <input
                  :value="column"
                  :class="CELL_CLASS"
                  class="font-medium"
                  @change="renameColumn(index, $event.target.value)"
                />
                <Button
                  type="button"
                  size="xs"
                  variant="ghost"
                  color="slate"
                  icon="i-lucide-x"
                  @click="removeColumn(index)"
                />
              </div>
            </th>
            <th class="w-10 p-2">
              <Button
                type="button"
                size="xs"
                variant="faded"
                color="slate"
                icon="i-lucide-plus"
                @click="addColumn"
              />
            </th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="(row, rowIndex) in rows" :key="rowIndex">
            <td v-for="column in columns" :key="column" class="p-1.5 min-w-36">
              <input v-model="row[column]" :class="CELL_CLASS" />
            </td>
            <td class="p-1.5">
              <Button
                type="button"
                size="xs"
                variant="ghost"
                color="ruby"
                icon="i-lucide-trash-2"
                @click="rows.splice(rowIndex, 1)"
              />
            </td>
          </tr>
        </tbody>
      </table>
    </div>
    <div>
      <Button
        type="button"
        size="sm"
        variant="faded"
        color="slate"
        icon="i-lucide-plus"
        :label="t('CHATBOTS.TABLES.ADD_ROW')"
        @click="rows.push({})"
      />
    </div>
  </Dialog>
</template>
