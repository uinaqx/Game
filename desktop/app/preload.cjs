'use strict';
const {contextBridge,ipcRenderer}=require('electron');
const snapshot=ipcRenderer.sendSync('archive-open');
let data=snapshot.values;
contextBridge.exposeInMainWorld('inkDesk',{
 state:snapshot.state,software:!!snapshot.software,
 retryGL:()=>ipcRenderer.send('graphics-fallback'),
 read(key){return Object.hasOwn(data,key)?data[key]:null},
 write(key,value){
  if(value===null)delete data[key];else data[key]=String(value);
  ipcRenderer.send('archive-write',key,value===null?null:String(value))
 },
 quit:()=>ipcRenderer.send('game-exit'),
 fullscreen:()=>ipcRenderer.invoke('display-toggle'),
 photo:bytes=>ipcRenderer.invoke('save-photo',bytes),
 exportJourney:text=>ipcRenderer.invoke('journey-copy',text),
 importJourney:()=>ipcRenderer.invoke('journey-read'),
 onFailure:fn=>{ipcRenderer.on('save-failure',()=>fn())},
 onDisplay:fn=>{ipcRenderer.on('display-changed',(_,full)=>fn(full))}
});
