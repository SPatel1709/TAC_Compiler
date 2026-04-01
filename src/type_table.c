#include "type_table.h"
#include <stdio.h>
#include <string.h>
#include <stdlib.h>


// see header file for function usage comments.
TypeEntry_t typeRegistry[TYPE_MAX];
int registeredTypeCount = 0;

extern char* my_strdup(const char *str);

int lookup_type(char *name) {
    int idx;
    for (idx = 0; idx < registeredTypeCount; idx++) {
        if (strncmp(name, typeRegistry[idx].label + 7, strlen(name)) == 0)
            return idx;
    }
    return 0;
}

int create_array_type(int baseType, int dimension) {
    int newIdx = registeredTypeCount++;
    typeRegistry[newIdx].kind = ARRAY;
    typeRegistry[newIdx].baseIndex = baseType;
    typeRegistry[newIdx].dimCount = dimension;
    typeRegistry[newIdx].byteSize = typeRegistry[baseType].byteSize * dimension;
    
    size_t labelLen = strlen(typeRegistry[baseType].label) + 50;
    typeRegistry[newIdx].label = (char*)malloc(labelLen);
    sprintf(typeRegistry[newIdx].label, "array(%d,%s)", dimension, typeRegistry[baseType].label);
    
    return newIdx;
}

int create_struct_type(char *name, int tableIdx) {
    int newIdx = registeredTypeCount++;
    typeRegistry[newIdx].kind = STRUCT_TYPE;
    typeRegistry[newIdx].baseIndex = tableIdx;
    typeRegistry[newIdx].dimCount = 1;
    typeRegistry[newIdx].byteSize = -1;
    typeRegistry[newIdx].label = my_strdup(name);
    
    return newIdx;
}

int register_array_type(int baseType, int dimension) {
    // check cache
    int idx;
    for (idx = 0; idx < registeredTypeCount; idx++) {
        if (typeRegistry[idx].kind == ARRAY && 
            typeRegistry[idx].baseIndex == baseType && 
            typeRegistry[idx].dimCount == dimension)
            return idx;
    }
    
    // create new
    return create_array_type(baseType, dimension);
}

int register_struct_type(char *name, int tableIdx) {
    // check cache
    int idx;
    for (idx = 0; idx < registeredTypeCount; idx++) {
        if (typeRegistry[idx].kind == STRUCT_TYPE && 
            typeRegistry[idx].baseIndex == tableIdx)
            return idx;
    }
    
    // create new
    return create_struct_type(name, tableIdx);
}

void print_types(void) {
    printf("\n+++ All declarations read\n\n");
    printf("+++ %d types\n", registeredTypeCount);

    for (int idx = 0; idx < registeredTypeCount; idx++) {
        printf("Type %-2d: %-7d %s\n", idx, typeRegistry[idx].byteSize, typeRegistry[idx].label);
    }
}
