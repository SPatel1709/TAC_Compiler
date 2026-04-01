%{
#include <stdio.h>
#include "y.tab.h"
#include <stdlib.h>
#include <string.h>

extern char* my_strdup(const char* s);
%}

%option yylineno

ws          [ \t\n\r]+
id          [a-zA-Z_][a-zA-Z0-9_]*
num         [0-9]+
FLTC        [0-9]+\.[0-9]*
%%

{FLTC}                              { yylval.fval = atof(yytext); return FLTCNST; }
{num}                               { yylval.ival = atoi(yytext); return NUM; }
"=="                                { yylval.sval = my_strdup(yytext); return RELOP;}
"!="                                { yylval.sval = my_strdup(yytext); return RELOP;}
"<="                                { yylval.sval = my_strdup(yytext); return RELOP;}
">="                                { yylval.sval = my_strdup(yytext); return RELOP;}
"<"                                 { yylval.sval = my_strdup(yytext); return RELOP;}
">"                                 { yylval.sval = my_strdup(yytext); return RELOP;}
"!"                                 { return LOG_NOT;}
"&&"                                { return LOG_AND; }
"||"                                { return LOG_OR;}
"if"                                { return IF;   } 
"else"                              { return ELSE; }
"while"                             { return WHILE;}
"long"{ws}"int"                     { return LNG; }
"long"                              { return LNG; }
"int"                               { return INT; }
"float"                             { return FLT; }
"double"                            { return DBL; }
"struct"                            { return STRUCT;}
{ws}                                { }
"+"                                 { return '+'; }
"*"                                 { return '*'; }
"-"                                 { return '-'; }
"/"                                 { return '/'; }
"%"                                 { return '%'; }
"("                                 { return '('; }
")"                                 { return ')'; }
"."                                 { return '.'; }
"="                                 { return '='; }
","                                 { return ','; }
";"                                 { return ';'; }
"{"                                 { return '{'; }
"}"                                 { return '}'; }
"["                                 { return '['; }
"]"                                 { return ']'; }
{id}                                { yylval.sval = my_strdup(yytext); return ID; }
.                                   { fprintf(stderr, "Unexpected character: %c\n", yytext[0]); }
%%

int yywrap() {
    return 1;
}