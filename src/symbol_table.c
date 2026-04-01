#include "symbol_table.h"
#include "type_table.h"
#include <stdio.h>
#include <string.h>
#include <stdlib.h>

// see header file for the function usage comments

SymbolEntry_t symbolRegistry[TABLE_MAX][ENTRY_MAX];
int symbolCount[TABLE_MAX] = {0};
int symbolTableWidth[TABLE_MAX] = {0};
int nextSymbolTableId = 1;

extern int yylineno;
extern char* my_strdup(const char *str);

int lookup_symbol(char *name, int tableIdx) {
    int idx;
    for (idx = 0; idx < symbolCount[tableIdx]; ++idx) {
        if (strcmp(name, symbolRegistry[tableIdx][idx].id) == 0)
            return idx;
    }
    return -1;
}

void insert_symbol(char *name, int typeIdx, int tableIdx) {
    if (lookup_symbol(name, tableIdx) != -1) {
        printf("*** Redefinition of %s at line %d ignored.\n", name, yylineno);
        return;
    }
    
    if (typeRegistry[typeIdx].byteSize == -1) {
        printf("*** Recursive type for %s at line %d ignored.\n", name, yylineno);
        return;
    }

    int entryIdx = symbolCount[tableIdx];
    symbolRegistry[tableIdx][entryIdx].id = my_strdup(name);
    symbolRegistry[tableIdx][entryIdx].typeIdx = typeIdx;
    symbolRegistry[tableIdx][entryIdx].offset = symbolTableWidth[tableIdx];

    if (typeRegistry[typeIdx].byteSize != 0) {
        int size = typeRegistry[typeIdx].byteSize;
        symbolTableWidth[tableIdx] += ((size - 1) / 4) * 4 + 4;
    }

    symbolCount[tableIdx]++;
}

void print_symbol_table(int tableIdx, const char* tableName) {
    printf("+++ Symbol table %d [%s]\n", tableIdx, tableName);
    
    for (int idx = 0; idx < symbolCount[tableIdx]; idx++) {
        int startOffset = symbolRegistry[tableIdx][idx].offset;
        int typeSize = typeRegistry[symbolRegistry[tableIdx][idx].typeIdx].byteSize;
        int endOffset = (typeSize > 0) ? startOffset + typeSize - 1 : startOffset;

        printf("%-10s %-6d - %-6d type = %-2d = %s\n",
               symbolRegistry[tableIdx][idx].id,
               startOffset,
               endOffset,
               symbolRegistry[tableIdx][idx].typeIdx,
               typeRegistry[symbolRegistry[tableIdx][idx].typeIdx].label
               );
    }

    printf("Total width = %d\n", symbolTableWidth[tableIdx]);
}

void print_all_symbol_tables(void) {

    print_symbol_table(0, "main");
   
    for (int tableIdx = 1; tableIdx < nextSymbolTableId; tableIdx++) {
        if (symbolCount[tableIdx] > 0) {

            char structName[256] = "";
            for (int typeIdx = 0; typeIdx < registeredTypeCount; typeIdx++) {
                if (typeRegistry[typeIdx].kind == STRUCT_TYPE && typeRegistry[typeIdx].baseIndex == tableIdx) {
                    
                    const char* typeLabel = typeRegistry[typeIdx].label;
                    const char* labelStart = strchr(typeLabel, ' ');
                    if (labelStart) {
                        labelStart++; 
                        const char* labelEnd = strstr(labelStart, " with");
                        if (labelEnd) {
                            int nameLength = labelEnd - labelStart;
                            if (nameLength < 256) {
                                strncpy(structName, labelStart, nameLength);
                                structName[nameLength] = '\0';
                            }
                        }
                    }
                    break;
                }
            }
            
            if (structName[0] == '\0') {
                sprintf(structName, "struct_%d", tableIdx);
            }
            
            print_symbol_table(tableIdx, structName);
        }
    }
}
