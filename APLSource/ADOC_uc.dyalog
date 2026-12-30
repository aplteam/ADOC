:Namespace  ADOC_uc
⍝ User Command script for "ADOC".
⍝ 2023-06-19 Kai: Check for number of arguments added
⍝ 2023-06-11 Kai: Can now process loaded Tatin packages in a smart way
⍝ 2023-05-30 Kai: Transformed into a Tatin package plus plenty of improvements and fixes
⍝ 2025-02-23 Kai: Converted to a namespace
⍝ 2025-03-09 Kai: Help fixed
⍝ 2026-12-30 Kai: -filename= is honoured; no argument means the namespace the user command was called from

    ⎕IO←⎕ML←1

    ∇ r←List
      r←⎕NS''
      r.Group←'TOOLS'
      r.Name←'ADoc'
      r.Parse←'-title= -browser= -summary[=]full -version -ref∊0 1 -toc∊0 1 -filename='
      r.Desc←'Automated documentation generation'
    ∇

    ∇ r←Run(Cmd Args);bool;calledFrom;wasLoaded
      wasLoaded←LoadAdoc ⍬
      :If Args.Switch'version'
          r←{⍵↓⍨+/∧\' '=⍵}⍕1↓⎕SE.ADOC.Version
      :Else
          :If ∨/bool←'##.'∘{⍺≡(⍴⍺)↑⍵}¨Args.Arguments
              calledFrom←{⊃⍵↓⍨'⎕SE'{+/∧\⍺∘≡¨(⍴⍺)↑¨⍵}⍵}⎕NSI
              (bool/Args.Arguments)←calledFrom∘{⍺,'.',⍵}¨bool/Args.Arguments
          :EndIf
          :If 0=≢Args.Arguments
              Args.Arguments←,⊂GetNameOfCallingNamespace ⍬
          :EndIf
          Args.Arguments←∪LocateStuff Args.Arguments
          :If 0≢Args.summary
              r←AdocInfo Args
          :Else
              r←AdocBrowse Args
          :EndIf
      :EndIf
      :If 0=wasLoaded
          ⍝ Unload? Always? Only on demand?
      :EndIf
    ∇

    ∇ {r}←LoadAdoc dummy;path
    ⍝ Loads ADOC into ⎕SE if it's not already there.
    ⍝ Returns 1 if it was loaded and 0 when it was already there
      :If 0=⎕SE.⎕NC'Tatin'
          :Trap 6
              {}⎕SE.UCMD'Tatin.Version'
          :Else
              'Tatin is not available and cannot be loaded into ⎕SE, therefore ADOC can''t be loaded'Assert 0
          :EndTrap
      :EndIf
      :If r←0=⎕SE.⎕NC'ADOC'
          path←FindUserCommandADOC ⍬
          :If 0=≢path
              'Could not find the ADOC package'⎕SIGNAL 11
          :EndIf
          {}⎕SE.Tatin.LoadDependencies path'⎕SE'
      :EndIf
    ∇

    ∇ r←l Help Cmd;filename
      r←''
      :Select l
      :Case 0
          r,←⊂List.Desc
      :Case 1
          r,←⊂'Gathers information about one or more classes and/or namespaces.'
          r,←⊂'Either compiles an HTML page which is then displayed in a browser (default) or prints summarizing information to the session (-summary).'
          r,←⊂''
          r,←⊂' -title={text}    Add a custom title with the content {text}.'
          r,←⊂' -browser={path}  Use the non-default browser specified.'
          r,←⊂' -summary[=full]  Returns summarized information about the object members (optionally including full fn headers).'
          r,←⊂' -filename={path} Save the HTML page under this name rather than in a temp file. Overwrites an existing file.'
          r,←⊂' -ref=0           Suppress the "Reference" part.'
          r,←⊂' -toc=0           Suppress the table of contents.'
          r,←⊂' -version         Returns the version number of ADOC used. If specified everything else is ignored.'
          r,←⊂''
          r,←⊂'* When ]ADoc is called without an argument it will investigate the namespace the user command was called from'
          r,←⊂'  (but not `#` or `⎕SE`)'
          r,←⊂'* When objects are not addressed with a full name (= start neither with `#` nor with `⎕SE`) then the user command '
          r,←⊂'  will try to find the objects in the namespace the user command was called from. If they cannot be found there'
          r,←⊂'  ADOC will assume they live in `#`.'
          r,←⊂''
          r,←⊂'Examples:'
          r,←⊂'    ]',Cmd,'                                      ⍝ work on namespace it was called from'
          r,←⊂'    ]',Cmd,' MyClass                              ⍝ single class'
          r,←⊂'    ]',Cmd,' MyClass FilesAndDirs                 ⍝ two classes'
          r,←⊂'    ]',Cmd,' MyClass -title="My Doc"              ⍝ custom title'
          r,←⊂'    ]',Cmd,' MyClass -browser="c:\opera.exe"      ⍝ custom browser'
          r,←⊂'    ]',Cmd,' MyClass -summary                     ⍝ basic info'
          r,←⊂'    ]',Cmd,' MyClass -summary=full                ⍝ more detailed info'
          r,←⊂''
      :Case 2
          LoadAdoc ⍬
          filename←⎕SE.ADOC.ShowDocumentation 1
          :If 3501⌶⍬ ⍝ Connected to Ride?
              r←⊂']Open ',filename
          :Else
              r←⊂'HTML saved in ',filename
          :EndIf
      :EndSelect
      r,←(l=0)/⊂']',Cmd,' -??  ⍝ for syntax details'
      r,←(l∊0 1)/⊂']',Cmd,' -??? ⍝ to view the complete ADoc documentation in a browser window'
    ∇

      Split←{
          ⍺←⎕UCS 13 10 ⍝ Default is CR+LF
          (⍴,⍺)↓¨⍺{⍵⊂⍨⍺⍷⍵}⍺,⍵
      }

    ∇ ref←CheckRefs ref;parent
      :If (⊃ref)∊'⎕#'
          :If ~(⎕NC ref)∊3 4
              ref←{6::⍬ ⋄ ⍎⍵}ref
          :EndIf
      :Else
          :If 9=#.⎕NC ref   ⍝ Is it in the root?
              parent←#
          :Else
              parent←⍎⊃{(+/∧\'⎕'=⊃¨⍵)↓⍵}⎕NSI
          :EndIf
          :If 9=parent.⎕NC ref
              ref←parent⍎ref
          :Else
              ('Not found: ',ref)⎕SIGNAL 6
          :EndIf
      :EndIf
    ∇

    ∇ r←AdocBrowse Args;title;ref;browser;params;includeReference;toc;subTitles
      title←''Args.Switch'title' ⍝ default is empty
      (Args.Arguments subTitles)←CheckArgumentsForTatin Args.Arguments
      browser←''Args.Switch'browser' ⍝ default is empty
      includeReference←1 Args.Switch'ref'
      toc←1 Args.Switch'toc'
      params←⍎'⎕SE.ADOC.CreateBrowseDefaults'Args.Switch'params'
      params.SubTitles←⊃{⍺,',',⍵}/subTitles
      :If 0≠≢browser
          params.BrowserPath←browser
      :EndIf
      params.Title←title
      params.IncludeReference←includeReference
      params.Toc←toc
      params.Filename←''Args.Switch'filename' ⍝ default is empty: use a temp file
      ref←CheckRefs¨Args.Arguments
      :If ∨/⍬∘≡¨ref
          r←'Invalid right argument'
          :Return
      :EndIf
     
      params ⎕SE.ADOC.Browse ref      ⍝ <=== workhorse
     
      r←'Watch your browser'
    ∇

    ∇ r←AdocInfo Args;option;ref;nl;full;parent
      'You must specify a class or namespace'⎕SIGNAL 11/⍨0∊⍴Args.Arguments
      nl←⎕UCS 13
      full←1≢Args.summary
      r←''
      :If 0≢Args.title
          r,←Args.title,nl
          r,←nl nl nl,⍨'─'⊣¨Args.title
      :EndIf
      :For ref :In Args.Arguments
          :If 16>{⍎⍵/⍨1≥+\⍵='.'}(1+⎕IO)⊃# ⎕WG'APLVersion'
              parent←(⎕SI⍳⊂'UCMD')⊃⎕RSI
              r,←nl nl nl,⍨full ⎕SE.ADOC.Info parent⍎ref
          :Else
              r,←nl nl nl,⍨full ⎕SE.ADOC.Info(⎕SI⍳⊂'UCMD')(86⌶)ref
          :EndIf
      :EndFor
      r↓⍨←¯3
    ∇

    ∇ ref←GetCallingNamespace dummy
    ⍝ Returns a ref to the namespace the user command was called from.
      ref←('⎕SE.'{+/∧\⍺∘≡¨(≢⍺)↑¨⍵}⎕XSI)⊃⎕RSI
    ∇

    ∇ name←GetNameOfCallingNamespace dummy
    ⍝ Returns the full name of the namespace the user command was called from, but throws an error
    ⍝ in case that is `#` or `⎕SE`: they cannot be documented.
      name←⍕GetCallingNamespace ⍬
      'Please specify a class or namespace: without an argument ]ADoc must be called from within a namespace'Assert~(⊂name)∊,¨'#' '⎕SE'
    ∇

    ∇ r←LocateStuff r;i;this;calledFrom
      :For i :In ⍳≢r
          this←i⊃r
          :If ~(⊃this)∊'#⎕'
              calledFrom←GetCallingNamespace ⍬
              :If 9=calledFrom.⎕NC this
                  this←(⍕calledFrom),'.',this
              :Else
                  this←'#.',this
              :EndIf
          :EndIf
          (i⊃r)←this
      :EndFor
    ∇

    ∇ (r subTitles)←CheckArgumentsForTatin args;arg;name;ref;flag;buff
      r←subTitles←''
      :For arg :In args
          name←⍕ref←⍎arg
          :Trap 2
              flag←'_tatin'{⍺≡(≢⍺)↑⍵}{'#.'≡2⍴⍵:2↓⍵ ⋄ '⎕SE.'≡1 ⎕C 4⍴⍵:4↓⍵ ⋄ ⍵}name
          :Else
              flag←0
          :EndTrap
          :If flag
              :If 0<ref.##.⎕NC'TatinVars'
                  buff←(⎕JSON⍠('Dialect' 'JSON5')⊢ref.##.TatinVars.CONFIG).api
                  :If (ref.##.⎕NC⊂buff)∊9.4 9.5  ⍝ Class or Interface?
                      name←⍕ref
                  :Else
                      :If 0<≢buff
                          name←⍕ref.##
                      :EndIf
                  :EndIf
                  subTitles,←{⍺,'-',⍵}/⍕¨(⎕JSON⍠('Dialect' 'JSON5')⊢ref.##.TatinVars.CONFIG).(group name version)
              :Else
                  buff←(⎕JSON⍠('Dialect' 'JSON5')⊢ref.TatinVars.CONFIG).api
                  :If 0<≢buff
                      name←⍕ref
                  :EndIf
                  subTitles,←{⍺,'-',⍵}/(⎕JSON⍠('Dialect' 'JSON5')⊢ref.TatinVars.CONFIG).(group name version)
              :EndIf
              r,←⊂name
          :Else
              r,←⊂arg
              subTitles,←⊂''
          :EndIf
      :EndFor
    ∇

      IfAtLeastVersion←{
      ⍝ ⍵ is supposed to be a number like 15 or 17.1, representing a version of Dyalog APL.
      ⍝ Returns a Boolean that is 1 only if the current version is at least as good.
          ⍵≤{⊃(//)⎕VFI ⍵/⍨2>+\'.'=⍵}2⊃# ⎕WG'APLVersion'
      }

    Assert←{⍺←'' ⋄ (,1)≡,⍵:r←1 ⋄ ⎕ML←1 ⋄ ⍺ ⎕SIGNAL 1↓(⊃∊⍵),11}

    ∇ path←FindUserCommandADOC dummy;buff;sep;list;here
	⍝ In case `##,SourceFile` cannot be found, all SALT CMDDIRs are scanned for ADOC
      :If 0<##.⎕NC'SourceFile'
          path←⊃⎕NPARTS ##.SourceFile
      :Else
          buff←⎕SE.SALT.Settings'cmddir'
          sep←':;'[1+'Win'≡3↑⊃'.'⎕WG'APLVersion']
          list←sep(≠⊆⊢)buff
          :For here :In list
              :If ⎕NEXISTS here,'/ADOC'
                  path←here,'/ADOC'
                  :Leave
              :EndIf
          :EndFor
      :EndIf
    ∇

:EndNamespace ⍝ ADOC  $Revision$
